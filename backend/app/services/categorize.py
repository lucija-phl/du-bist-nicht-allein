"""Kategorie-Vorschlaege per Postgres-Volltextsuche.

Jede Unterkategorie hat Keywords (Tabelle keyword); vorgeschlagen werden also Unterkategorien,
jeweils mit ihrer Hauptkategorie (parent). Postgres zerlegt Text und Keywords in
deutsche Wortstaemme: "verfolgen" und "Verfolgung" werden beide zu "verfolg".
Partizipien wie "verfolgt" werden aber NICHT gekuerzt. Deshalb vergleichen wir
Einzelwort-Keywords zusaetzlich per Praefix in BEIDE Richtungen:

- exakt:      Keyword-Stamm kommt genau so im Text vor
- Praefix:    Keyword-Stamm ist der Anfang eines Text-Stamms
              ("Stalker" -> stalk trifft "Stalkerin" -> stalkerin)
- umgekehrt:  ein Text-Stamm ist der Anfang des Keyword-Stamms
              ("verfolgt" -> verfolgt trifft "Verfolgung" -> verfolg)

Grenzen (bewusst in Kauf genommen, es sind nur Vorschlaege):
- Beide Praefix-Richtungen erst ab 5 Zeichen, sonst Fehlalarme ("hass" wuerde "haesslich" treffen).
  Deshalb trifft z. B. "Hacker" (hack) nicht "Hackerangriff".
- Partizipien mit "ge-" werden nicht erkannt ("gemobbt" vs. "Mobbing"); dafuer stehen
  in seed.sql beide Formen als Keyword.
- Phrasen ("intime Bilder") werden als Phrase ueber Wortstaemme gesucht, ohne Praefix.
  Enthaelt eine Phrase Stoppwoerter ("in meinem Namen"), muss sie wortgenau im Text stehen.
"""
from dataclasses import dataclass

from psycopg2.extensions import cursor

# Mindestlaenge eines Wortstamms fuer die Praefix-Vergleiche
MIN_PREFIX_LENGTH = 5


@dataclass
class CategorySuggestion:
    id: int
    name: str
    matched_keywords: list[str]  # welche Keywords getroffen haben (macht den Vorschlag nachvollziehbar)
    rank: float                  # Anzahl getroffener Keywords (je hoeher, desto passender)
    parent: str | None           # Hauptkategorie der vorgeschlagenen Unterkategorie


SUGGEST_SQL = """
    WITH doc AS (
        -- Text der Geschichte als tsvector (Geschichte ist beim Pruefen noch nicht gespeichert)
        SELECT to_tsvector('german', %(text)s) AS v
    ),
    doc_lexemes AS (
        -- alle Wortstaemme des Textes einzeln (fuer den umgekehrten Vergleich)
        SELECT u.lexeme FROM doc, unnest(doc.v) AS u
    ),
    kw AS (
        -- Keywords mit ihren Wortstaemmen
        SELECT k.word, k.category_id,
               ARRAY(SELECT t.lexeme FROM unnest(to_tsvector('german', k.word)) AS t) AS lexemes
        FROM keyword k
    ),
    hits AS (
        SELECT kw.category_id, kw.word
        FROM kw, doc
        WHERE CASE
            -- Keyword ohne verwertbaren Stamm (nur Stoppwoerter): nie treffen
            WHEN cardinality(kw.lexemes) = 0 THEN false
            -- Phrase mit Stoppwoertern ("in meinem Namen" -> nur noch 'nam'): sonst wuerde jedes
            -- "Namen" treffen. Deshalb muss die Phrase zusaetzlich wortgenau im Text stehen.
            WHEN cardinality(kw.lexemes) < cardinality(regexp_split_to_array(trim(kw.word), '\\s+'))
                THEN doc.v @@ phraseto_tsquery('german', kw.word)
                 AND to_tsvector('simple', %(text)s) @@ phraseto_tsquery('simple', kw.word)
            -- Phrase (Leerzeichen) oder mehrere Staemme (z. B. "Fake-Profil"): als Phrase
            WHEN kw.word LIKE '%% %%' OR cardinality(kw.lexemes) > 1
                THEN doc.v @@ phraseto_tsquery('german', kw.word)
            -- Einzelwort: exakt, Praefix oder umgekehrt
            ELSE doc.v @@ quote_literal(kw.lexemes[1])::tsquery
              OR (length(kw.lexemes[1]) >= %(min_len)s
                  AND doc.v @@ (quote_literal(kw.lexemes[1]) || ':*')::tsquery)
              OR EXISTS (SELECT 1 FROM doc_lexemes d
                         WHERE length(d.lexeme) >= %(min_len)s
                           AND left(kw.lexemes[1], length(d.lexeme)) = d.lexeme)
        END
    )
    SELECT c.id, c.name, array_agg(h.word ORDER BY h.word), count(*), p.name
    FROM hits h
    JOIN category c ON c.id = h.category_id
    LEFT JOIN category p ON p.id = c.parent_id
    WHERE c.approved                -- nur freigegebene Kategorien vorschlagen
    GROUP BY c.id, c.name, p.name
    ORDER BY count(*) DESC, c.name
"""


def suggest_categories(cur: cursor, text: str) -> list[CategorySuggestion]:
    """Liefert passende Kategorien zum Text, beste zuerst."""
    # Text als Parameter -> kein SQL-Injection-Risiko
    cur.execute(SUGGEST_SQL, {"text": text, "min_len": MIN_PREFIX_LENGTH})
    return [
        CategorySuggestion(id=r[0], name=r[1], matched_keywords=list(r[2]), rank=float(r[3]), parent=r[4])
        for r in cur.fetchall()
    ]
