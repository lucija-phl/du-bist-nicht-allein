# Endpunkte fuer das Formular: Auswahlwerte und Hilfsangebote.
from fastapi import APIRouter, Depends, Query
from psycopg2 import sql
from psycopg2.extensions import connection, cursor

from app.db import get_conn
from app.models import CategoryOption, HelpOffer, Option, OptionsResponse

router = APIRouter(tags=["options"])


def _fetch_options(cur: cursor, table: str) -> list[Option]:
    """Liest alle Eintraege (id, name) einer Lookup-Tabelle, sortiert nach id.

    Die id-Reihenfolge entspricht der Reihenfolge in seed.sql (= Reihenfolge im Formular).
    """
    # sql.Identifier setzt den Tabellennamen sicher ein (Schutz vor SQL-Injection)
    query = sql.SQL("SELECT id, name FROM {} ORDER BY id").format(sql.Identifier(table))
    cur.execute(query)
    return [Option(id=row[0], name=row[1]) for row in cur.fetchall()]


@router.get("/options", response_model=OptionsResponse)
def get_options(conn: connection = Depends(get_conn, scope="function")):
    """Alle Auswahlwerte fuer das Formular in EINER Antwort."""
    with conn.cursor() as cur:
        # Kategorien mit Glossartext; selbst angelegte erst nach Freigabe anzeigen
        cur.execute("SELECT id, name, description FROM category WHERE approved ORDER BY id")
        categories = [CategoryOption(id=r[0], name=r[1], description=r[2]) for r in cur.fetchall()]
        return OptionsResponse(
            genders=_fetch_options(cur, "gender"),
            age_groups=_fetch_options(cur, "age_group"),
            perpetrator_relations=_fetch_options(cur, "perpetrator_relation"),
            time_since=_fetch_options(cur, "time_since"),
            frequencies=_fetch_options(cur, "frequency"),
            help_sources=_fetch_options(cur, "help_source"),
            help_ratings=_fetch_options(cur, "help_rating"),
            platforms=_fetch_options(cur, "platform"),
            categories=categories,
        )


def help_offers_for(
    cur: cursor, category_ids: list[int] | None, fallback_all: bool = False
) -> list[HelpOffer]:
    """Hilfsangebote zu Kategorien (None/leer: alle).

    fallback_all=True: passt zu keiner Kategorie ein Angebot (z. B. nur "Sonstige"),
    werden alle Angebote geliefert, damit niemand ohne Hilfe-Hinweis bleibt.
    """
    offers = _query_help_offers(cur, category_ids)
    if not offers and fallback_all:
        offers = _query_help_offers(cur, None)
    return offers


def _query_help_offers(cur: cursor, category_ids: list[int] | None) -> list[HelpOffer]:
    """Die eigentliche Abfrage: Angebote zu den Kategorien, ohne Kategorien alle."""
    if category_ids:
        # DISTINCT: ein Angebot, das zu mehreren Kategorien passt, nur einmal liefern.
        # Die IDs gehen als Parameter (%s) an die DB, nie direkt in den SQL-Text.
        cur.execute(
            """
            SELECT DISTINCT h.id, h.name, h.url, h.description
            FROM help_offer h
            JOIN category_help_offer ch ON ch.help_offer_id = h.id
            WHERE ch.category_id = ANY(%s)
            ORDER BY h.name
            """,
            (category_ids,),
        )
    else:
        cur.execute("SELECT id, name, url, description FROM help_offer ORDER BY name")
    return [HelpOffer(id=r[0], name=r[1], url=r[2], description=r[3]) for r in cur.fetchall()]


@router.get("/help-offers", response_model=list[HelpOffer])
def get_help_offers(
    # mehrere IDs moeglich: /help-offers?category_id=1&category_id=3
    category_id: list[int] | None = Query(default=None),
    conn: connection = Depends(get_conn, scope="function"),
):
    """Hilfsangebote zu den gewaehlten Kategorien (Seite nach "Weiter").

    Ohne Parameter oder ohne passendes Angebot (z. B. nur "Sonstige"): alle Angebote.
    """
    with conn.cursor() as cur:
        return help_offers_for(cur, category_id, fallback_all=True)
