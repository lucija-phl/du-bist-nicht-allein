# Alles rund um die Datenbank-Verbindungen (Connection-Pool).
import logging
from collections.abc import Iterator

from fastapi import HTTPException
from psycopg2.extensions import connection
from psycopg2.pool import ThreadedConnectionPool

from app.config import DATABASE_URL

logger = logging.getLogger(__name__)

# Der Pool haelt einige Verbindungen offen, damit nicht jede Anfrage
# neu verbinden muss (Netzwerk + SSL + Login dauern spuerbar).
# None = noch nicht verbunden bzw. DB nicht erreichbar.
_pool: ThreadedConnectionPool | None = None


def init_pool() -> None:
    """Oeffnet den Pool. Klappt das nicht, laeuft die App trotzdem weiter."""
    global _pool
    try:
        # 1 bis 10 gleichzeitige Verbindungen
        _pool = ThreadedConnectionPool(minconn=1, maxconn=10, dsn=DATABASE_URL)
        logger.info("Datenbankverbindung hergestellt.")
    except Exception as exc:
        # z. B. VPN aus oder falsches Passwort: nur warnen, nicht abstuerzen
        _pool = None
        logger.warning("Datenbank nicht erreichbar: %s", exc)


def close_pool() -> None:
    """Schliesst alle Verbindungen beim Beenden der App."""
    global _pool
    if _pool is not None:
        _pool.closeall()
        _pool = None


def get_conn() -> Iterator[connection]:
    """FastAPI-Dependency: leiht eine Verbindung aus dem Pool und gibt sie danach zurueck.

    WICHTIG: immer mit Depends(get_conn, scope="function") einbinden. Sonst laeuft der
    Commit erst, NACHDEM die Antwort verschickt ist: scheitert er, haette die Person
    schon "gespeichert" (und einen Loesch-Code) gesehen, obwohl nichts gespeichert ist.
    """
    if _pool is None:
        init_pool()  # zweiter Versuch, falls die DB beim Start nicht erreichbar war
    if _pool is None:
        # 503 = "Dienst nicht verfuegbar"
        raise HTTPException(status_code=503, detail="Datenbank nicht erreichbar")
    conn = _pool.getconn()  # Verbindung ausleihen
    try:
        yield conn          # hier laeuft der Code des Endpunkts
        conn.commit()       # alles gut gegangen -> Aenderungen speichern
    except Exception:
        conn.rollback()     # Fehler -> Aenderungen verwerfen
        raise
    finally:
        _pool.putconn(conn)  # Verbindung immer zurueck in den Pool geben
