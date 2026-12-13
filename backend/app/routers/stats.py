# Zahlen fuer die Grafiken: GET /stats?group_by=...
# Nutzt dieselben Filter wie GET /stories (siehe app/services/story_filters.py).
from fastapi import APIRouter, Depends, Query
from psycopg2.extensions import connection, cursor

from app.db import get_conn
from app.models import StatsDimension, StatsGroup, StatsResponse
from app.services.story_filters import HELP_USED, PUBLIC_CATEGORY_ID, PUBLIC_MAIN_ID, StoryFilters

router = APIRouter(tags=["stats"])

NOT_ANSWERED = "nicht beantwortet"  # Frage leer gelassen

# Einfachauswahl: group_by -> (Lookup-Tabelle, Spalte in story). Feste Liste, nie Nutzereingabe.
SINGLE_CHOICE = {
    "gender": ("gender", "gender_id"),
    "age_group": ("age_group", "age_group_id"),
    "perpetrator_relation": ("perpetrator_relation", "perpetrator_relation_id"),
    "time_since": ("time_since", "time_since_id"),
    "frequency": ("frequency", "frequency_id"),
}

# ja/nein-Fragen: group_by -> (Spalte in story, Name fuer true, Name fuer false)
YES_NO = {
    "only_digital": ("only_digital", "ja", "nein"),
    "ongoing": ("ongoing", "dauert noch an", "liegt in der Vergangenheit"),
}


def _rows(cur: cursor) -> list[StatsGroup]:
    return [StatsGroup(name=r[0], count=r[1]) for r in cur.fetchall()]


@router.get("/stats", response_model=StatsResponse)
def get_stats(
    group_by: StatsDimension = Query(description="Nach welchem Merkmal gruppiert wird"),
    filters: StoryFilters = Depends(),
    conn: connection = Depends(get_conn, scope="function"),
):
    """Anzahl Geschichten pro Gruppe, z. B. pro Plattform. Alle Gruppen, auch mit 0."""
    where, params = filters.where()
    # f = die gefilterten Geschichten; alle Zaehlungen arbeiten nur darauf
    with_f = f"WITH f AS (SELECT s.* FROM story s WHERE {where})"

    with conn.cursor() as cur:
        cur.execute(f"{with_f} SELECT count(*) FROM f", params)
        total = cur.fetchone()[0]

        if group_by in SINGLE_CHOICE:
            table, column = SINGLE_CHOICE[group_by]
            # LEFT JOIN: auch Antworten mit 0 Geschichten erscheinen; Reihenfolge wie in seed.sql
            cur.execute(
                f"""{with_f}
                SELECT l.name, count(f.id) FROM {table} l
                LEFT JOIN f ON f.{column} = l.id
                GROUP BY l.id, l.name ORDER BY l.id""",
                params,
            )
            groups = _rows(cur)
            cur.execute(f"{with_f} SELECT count(*) FROM f WHERE f.{column} IS NULL", params)
            unanswered = cur.fetchone()[0]
            if unanswered:
                groups.append(StatsGroup(name=NOT_ANSWERED, count=unanswered))

        elif group_by in YES_NO:
            column, yes, no = YES_NO[group_by]
            cur.execute(f"{with_f} SELECT {column}, count(*) FROM f GROUP BY {column}", params)
            counts = {r[0]: r[1] for r in cur.fetchall()}
            groups = [StatsGroup(name=yes, count=counts.get(True, 0)),
                      StatsGroup(name=no, count=counts.get(False, 0))]
            if counts.get(None):
                groups.append(StatsGroup(name=NOT_ANSWERED, count=counts[None]))

        elif group_by == "platform":
            # eine Geschichte kann in mehreren Gruppen zaehlen
            cur.execute(
                f"""{with_f}
                SELECT p.name, count(f.id) FROM platform p
                LEFT JOIN story_platform x ON x.platform_id = p.id
                LEFT JOIN f ON f.id = x.story_id
                GROUP BY p.id, p.name ORDER BY p.id""",
                params,
            )
            groups = _rows(cur)

        elif group_by == "help_source":
            # wie viele Geschichten die Stelle wirklich genutzt haben ("nicht in Anspruch genommen" zaehlt nicht)
            cur.execute(
                f"""{with_f}
                SELECT h.name, count(f.id) FROM help_source h
                LEFT JOIN story_help_source sh ON sh.help_source_id = h.id AND {HELP_USED}
                LEFT JOIN f ON f.id = sh.story_id
                GROUP BY h.id, h.name ORDER BY h.id""",
                params,
            )
            groups = _rows(cur)

        elif group_by == "help_rating":
            # zaehlt Bewertungen (Zeilen der Hilfe-Tabelle), nicht Geschichten.
            # Mit help_source_id-Filter nur die Bewertungen dieser Stelle(n).
            source_cond, source_params = "", []
            if filters.help_source_id:
                source_cond, source_params = "AND sh.help_source_id = ANY(%s)", [filters.help_source_id]
            cur.execute(
                f"""{with_f}
                SELECT r.name, count(f.id) FROM help_rating r
                LEFT JOIN story_help_source sh ON sh.help_rating_id = r.id {source_cond}
                LEFT JOIN f ON f.id = sh.story_id
                GROUP BY r.id, r.name ORDER BY r.id""",
                params + source_params,
            )
            groups = _rows(cur)

        else:  # category (Hauptkategorien) oder subcategory
            # nicht freigegebene (eigene) Kategorien zaehlen als "Sonstige";
            # DISTINCT, damit eine Geschichte nur 1x pro Gruppe zaehlt (z. B. 2 Unterkategorien
            # derselben Hauptkategorie oder 2 eigene Kategorien)
            if group_by == "category":
                public_id = PUBLIC_MAIN_ID
                groups_cond = "oc.parent_id IS NULL"
            else:
                # alle waehlbaren: Unterkategorien und "Sonstige" (Hauptkategorie ohne Unterkategorien)
                public_id = PUBLIC_CATEGORY_ID
                groups_cond = "NOT EXISTS (SELECT 1 FROM category k WHERE k.parent_id = oc.id)"
            cur.execute(
                f"""{with_f}
                SELECT oc.name, count(DISTINCT x.story_id) FROM category oc
                LEFT JOIN (
                    SELECT sc.story_id, {public_id} AS public_id
                    FROM story_category sc
                    JOIN category c ON c.id = sc.category_id
                    JOIN f ON f.id = sc.story_id
                ) x ON x.public_id = oc.id
                WHERE oc.approved AND {groups_cond}
                GROUP BY oc.id, oc.name ORDER BY COALESCE(oc.parent_id, oc.id), oc.id""",
                params,
            )
            groups = _rows(cur)

    return StatsResponse(group_by=group_by, total=total, groups=groups)
