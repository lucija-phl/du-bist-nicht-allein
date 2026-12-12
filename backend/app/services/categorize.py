"""Kategorie-Vorschlaege per Postgres-Volltextsuche.

Jede Kategorie hat Keywords (Tabelle keyword). Postgres zerlegt Text und Keywords in
deutsche Wortstaemme: "verfolgen" trifft auch "Verfolgung" (beides -> verfolg).
Partizipien wie "verfolgt" werden aber NICHT gekuerzt, deshalb stehen in seed.sql
beide Formen ("verfolgt" und "verfolgen").
"""
from dataclasses import dataclass

from psycopg2.extensions import cursor


@dataclass
class CategorySuggestion:
    id: int
    name: str
    matched_keywords: list[str]  # welche Keywords getroffen haben (macht den Vorschlag nachvollziehbar)
    rank: float                  # je hoeher, desto besser passt die Kategorie


# Die Geschichte ist beim Pruefen noch NICHT gespeichert, deshalb wird der Text
# direkt in der Abfrage zerlegt (to_tsvector) statt die Spalte search_vector zu nutzen.
# phraseto_tsquery: Keywords duerfen auch Phrasen sein ("Standort geteilt").
SUGGEST_SQL = """
    WITH doc AS (SELECT to_tsvector('german', %s) AS v)
    SELECT c.id,
           c.name,
           array_agg(k.word ORDER BY k.word)                           AS matched,
           sum(ts_rank(doc.v, phraseto_tsquery('german', k.word)))     AS rank
    FROM doc
    JOIN keyword k  ON doc.v @@ phraseto_tsquery('german', k.word)
    JOIN category c ON c.id = k.category_id
    WHERE c.approved                -- nur freigegebene Kategorien vorschlagen
    GROUP BY c.id, c.name
    ORDER BY rank DESC, c.name
"""


def suggest_categories(cur: cursor, text: str) -> list[CategorySuggestion]:
    """Liefert passende Kategorien zum Text, beste zuerst."""
    cur.execute(SUGGEST_SQL, (text,))  # Text als Parameter -> kein SQL-Injection-Risiko
    return [
        CategorySuggestion(id=r[0], name=r[1], matched_keywords=list(r[2]), rank=round(float(r[3]), 4))
        for r in cur.fetchall()
    ]
