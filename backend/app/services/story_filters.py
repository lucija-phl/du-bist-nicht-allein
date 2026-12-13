"""Gemeinsame Filter fuer GET /stories (Liste) und GET /stats (Grafiken).

Beide Endpunkte nutzen DIESELBEN Filter, damit Liste und Grafik immer
dieselben Geschichten meinen.

Kombination:
- innerhalb eines Filters ODER   (platform_id=1&platform_id=3 -> Plattform 1 oder 3)
- zwischen Filtern UND           (Plattform 1 und Beziehung 2)
"""
from fastapi import Query

# id von "Sonstige" (Hauptkategorie ohne Unterkategorien, sammelt auch eigene Kategorien)
SONSTIGE_ID = "(SELECT id FROM category WHERE name = 'Sonstige' AND parent_id IS NULL)"

# Bausteine fuer eine Zeile c der Tabelle category, auf die eine Geschichte zeigt
# (Unterkategorie, "Sonstige" oder eine eigene Kategorie). Von Filter, Liste und Statistik genutzt.
# Oeffentliche id der gewaehlten Kategorie: nicht freigegebene (eigene) zaehlen als "Sonstige"
PUBLIC_CATEGORY_ID = f"CASE WHEN c.approved THEN c.id ELSE {SONSTIGE_ID} END"
# Oeffentliche id der Hauptkategorie: bei Unterkategorien die uebergeordnete. Eine eigene
# (nicht freigegebene) Kategorie zaehlt zu der Hauptkategorie, die die Person gewaehlt hat;
# als eigene neue Hauptkategorie bis zur Freigabe zu "Sonstige".
PUBLIC_MAIN_ID = (f"CASE WHEN c.approved THEN COALESCE(c.parent_id, c.id) "
                  f"ELSE COALESCE(c.parent_id, {SONSTIGE_ID}) END")

# Bewertung in der Hilfe-Tabelle, die "Stelle nicht genutzt" bedeutet
NOT_USED_RATING = "nicht in Anspruch genommen"
# Bedingung fuer eine Zeile sh in story_help_source: Stelle wurde wirklich genutzt
HELP_USED = f"sh.help_rating_id <> (SELECT id FROM help_rating WHERE name = '{NOT_USED_RATING}')"


class StoryFilters:
    """Filter-Parameter aus der URL. Wird per Depends() in die Endpunkte gegeben."""

    def __init__(
        self,
        category_id: list[int] | None = Query(
            default=None,
            description="Haupt- oder Unterkategorie(n), ODER-verknuepft. Eine Hauptkategorie "
                        "trifft alle Geschichten ihrer Unterkategorien"),
        platform_id: list[int] | None = Query(default=None, description="Plattform(en), ODER-verknuepft"),
        gender_id: list[int] | None = Query(default=None),
        age_group_id: list[int] | None = Query(default=None),
        perpetrator_relation_id: list[int] | None = Query(default=None),
        time_since_id: list[int] | None = Query(default=None),
        frequency_id: list[int] | None = Query(default=None),
        only_digital: bool | None = Query(default=None),
        ongoing: bool | None = Query(default=None, description="true = dauert noch an"),
        help_source_id: list[int] | None = Query(
            default=None, description="Hilfe-Stelle(n), die genutzt wurden (nicht 'nicht in Anspruch genommen')"),
    ):
        self.category_id = category_id
        self.platform_id = platform_id
        self.gender_id = gender_id
        self.age_group_id = age_group_id
        self.perpetrator_relation_id = perpetrator_relation_id
        self.time_since_id = time_since_id
        self.frequency_id = frequency_id
        self.only_digital = only_digital
        self.ongoing = ongoing
        self.help_source_id = help_source_id

    def where(self) -> tuple[str, list]:
        """Baut die WHERE-Bedingung fuer die Tabelle story (Alias s) und die Parameter dazu.

        Nur feste SQL-Bausteine aus diesem Code; alle Werte gehen als Parameter (%s) an die DB.
        """
        parts = ["s.status = 'published'"]  # immer nur veroeffentlichte Geschichten
        params: list = []

        # Einfachauswahl-Spalten direkt in story
        for column, values in [
            ("gender_id", self.gender_id),
            ("age_group_id", self.age_group_id),
            ("perpetrator_relation_id", self.perpetrator_relation_id),
            ("time_since_id", self.time_since_id),
            ("frequency_id", self.frequency_id),
        ]:
            if values:
                parts.append(f"s.{column} = ANY(%s)")
                params.append(values)

        # ja/nein-Spalten
        for column, value in [("only_digital", self.only_digital), ("ongoing", self.ongoing)]:
            if value is not None:
                parts.append(f"s.{column} = %s")
                params.append(value)

        # Mehrfachauswahl ueber Verknuepfungstabellen: "gibt es eine passende Verknuepfung?"
        if self.category_id:
            # passt, wenn die Unterkategorie ODER ihre Hauptkategorie gesucht ist
            parts.append(
                "EXISTS (SELECT 1 FROM story_category sc JOIN category c ON c.id = sc.category_id "
                f"WHERE sc.story_id = s.id AND ({PUBLIC_CATEGORY_ID} = ANY(%s) OR {PUBLIC_MAIN_ID} = ANY(%s)))"
            )
            params += [self.category_id, self.category_id]
        if self.platform_id:
            parts.append(
                "EXISTS (SELECT 1 FROM story_platform sp "
                "WHERE sp.story_id = s.id AND sp.platform_id = ANY(%s))"
            )
            params.append(self.platform_id)
        if self.help_source_id:
            parts.append(
                "EXISTS (SELECT 1 FROM story_help_source sh "
                f"WHERE sh.story_id = s.id AND sh.help_source_id = ANY(%s) AND {HELP_USED})"
            )
            params.append(self.help_source_id)

        return " AND ".join(parts), params
