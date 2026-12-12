# Zahlen fuer die Grafiken: GET /stats?group_by=...
# Nutzt dieselben Filter wie GET /stories (siehe app/services/story_filters.py).
from fastapi import APIRouter, Depends, Query
from psycopg2.extensions import connection

from app.db import get_conn
from app.models import StatsDimension, StatsGroup, StatsResponse
from app.services.story_filters import PUBLIC_CATEGORY_ID, StoryFilters

router = APIRouter(tags=["stats"])

NOT_ANSWERED = "nicht beantwortet"  # Frage leer gelassen (anders als die Auswahl "keine Angabe")

# Einfachauswahl: group_by -> (Lookup-Tabelle, Spalte in story). Feste Liste, nie Nutzereingabe.
SINGLE_CHOICE = {
    "gender": ("gender", "gender_id"),
    "age_group": ("age_group", "age_group_id"),
    "perpetrator_relation": ("perpetrator_relation", "perpetrator_relation_id"),
    "time_since": ("time_since", "time_since_id"),
}

# Mehrfachauswahl: group_by -> (Lookup-Tabelle, Verknuepfungstabelle, Spalte darin)
MULTI_CHOICE = {
    "platform": ("platform", "story_platform", "platform_id"),
    "help_source": ("help_source", "story_help_source", "help_source_id"),
}


@router.get("/stats", response_model=StatsResponse)
def get_stats(
    group_by: StatsDimension = Query(description="Nach welchem Merkmal gruppiert wird"),
    filters: StoryFilters = Depends(),
    conn: connection = Depends(get_conn),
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
            groups = [StatsGroup(name=r[0], count=r[1]) for r in cur.fetchall()]
            cur.execute(f"{with_f} SELECT count(*) FROM f WHERE f.{column} IS NULL", params)
            unanswered = cur.fetchone()[0]
            if unanswered:
                groups.append(StatsGroup(name=NOT_ANSWERED, count=unanswered))

        elif group_by in MULTI_CHOICE:
            table, link, column = MULTI_CHOICE[group_by]
            # eine Geschichte kann in mehreren Gruppen zaehlen
            cur.execute(
                f"""{with_f}
                SELECT l.name, count(f.id) FROM {table} l
                LEFT JOIN {link} x ON x.{column} = l.id
                LEFT JOIN f ON f.id = x.story_id
                GROUP BY l.id, l.name ORDER BY l.id""",
                params,
            )
            groups = [StatsGroup(name=r[0], count=r[1]) for r in cur.fetchall()]

        elif group_by == "category":
            # nicht freigegebene (eigene) Kategorien zaehlen als "Sonstige";
            # DISTINCT, damit eine Geschichte mit 2 eigenen Kategorien nur 1x bei "Sonstige" zaehlt
            cur.execute(
                f"""{with_f}
                SELECT oc.name, count(DISTINCT x.story_id) FROM category oc
                LEFT JOIN (
                    SELECT sc.story_id, {PUBLIC_CATEGORY_ID} AS public_id
                    FROM story_category sc
                    JOIN category c ON c.id = sc.category_id
                    JOIN f ON f.id = sc.story_id
                ) x ON x.public_id = oc.id
                WHERE oc.approved
                GROUP BY oc.id, oc.name ORDER BY oc.id""",
                params,
            )
            groups = [StatsGroup(name=r[0], count=r[1]) for r in cur.fetchall()]

        else:  # only_digital
            cur.execute(f"{with_f} SELECT only_digital, count(*) FROM f GROUP BY only_digital", params)
            counts = {r[0]: r[1] for r in cur.fetchall()}
            groups = [StatsGroup(name="ja", count=counts.get(True, 0)),
                      StatsGroup(name="nein", count=counts.get(False, 0))]
            if counts.get(None):
                groups.append(StatsGroup(name=NOT_ANSWERED, count=counts[None]))

    return StatsResponse(group_by=group_by, total=total, groups=groups)
