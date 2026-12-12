"""Gemeinsame Filter fuer GET /stories (Liste) und GET /stats (Grafiken).

Beide Endpunkte nutzen DIESELBEN Filter, damit Liste und Grafik immer
dieselben Geschichten meinen.

Kombination:
- innerhalb eines Filters ODER   (platform_id=1&platform_id=3 -> Plattform 1 oder 3)
- zwischen Filtern UND           (Plattform 1 und Beziehung 2)
"""
from fastapi import Query

# Bildet jede Kategorie auf ihre OEFFENTLICHE id ab: nicht freigegebene (eigene)
# Kategorien zaehlen als "Sonstige". Wird von Filter und Statistik genutzt.
PUBLIC_CATEGORY_ID = (
    "CASE WHEN c.approved THEN c.id "
    "ELSE (SELECT id FROM category WHERE name = 'Sonstige') END"
)


class StoryFilters:
    """Filter-Parameter aus der URL. Wird per Depends() in die Endpunkte gegeben."""

    def __init__(
        self,
        category_id: list[int] | None = Query(default=None, description="Kategorie(n), ODER-verknuepft"),
        platform_id: list[int] | None = Query(default=None, description="Plattform(en), ODER-verknuepft"),
        gender_id: list[int] | None = Query(default=None),
        age_group_id: list[int] | None = Query(default=None),
        perpetrator_relation_id: list[int] | None = Query(default=None),
        time_since_id: list[int] | None = Query(default=None),
        only_digital: bool | None = Query(default=None),
        q: str | None = Query(default=None, max_length=200,
                              description='Freitextsuche, z. B. verfolgt oder "Standort geteilt"'),
    ):
        self.category_id = category_id
        self.platform_id = platform_id
        self.gender_id = gender_id
        self.age_group_id = age_group_id
        self.perpetrator_relation_id = perpetrator_relation_id
        self.time_since_id = time_since_id
        self.only_digital = only_digital
        self.q = q.strip() if q and q.strip() else None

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
        ]:
            if values:
                parts.append(f"s.{column} = ANY(%s)")
                params.append(values)

        if self.only_digital is not None:
            parts.append("s.only_digital = %s")
            params.append(self.only_digital)

        # Mehrfachauswahl ueber Verknuepfungstabellen: "gibt es eine passende Verknuepfung?"
        if self.category_id:
            parts.append(
                "EXISTS (SELECT 1 FROM story_category sc JOIN category c ON c.id = sc.category_id "
                f"WHERE sc.story_id = s.id AND {PUBLIC_CATEGORY_ID} = ANY(%s))"
            )
            params.append(self.category_id)
        if self.platform_id:
            parts.append(
                "EXISTS (SELECT 1 FROM story_platform sp "
                "WHERE sp.story_id = s.id AND sp.platform_id = ANY(%s))"
            )
            params.append(self.platform_id)

        # Freitextsuche ueber die vorberechnete Spalte (nutzt den GIN-Index)
        if self.q:
            parts.append("s.search_vector @@ websearch_to_tsquery('german', %s)")
            params.append(self.q)

        return " AND ".join(parts), params
