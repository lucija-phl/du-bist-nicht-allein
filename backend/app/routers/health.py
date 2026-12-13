# Health-Check: zeigt, ob die App laeuft und die Datenbank erreichbar ist.
from fastapi import APIRouter, Depends
from psycopg2.extensions import connection

from app.db import get_conn

# Router = Sammlung von Endpunkten; "tags" gruppiert sie in der Doku unter /docs
router = APIRouter(tags=["health"])


@router.get("/health")
def health(conn: connection = Depends(get_conn, scope="function")):
    """Prueft, ob die Datenbank erreichbar ist (503, falls nicht)."""
    # Depends(get_conn) holt automatisch eine Verbindung aus dem Pool.
    # So sehen spaeter alle Endpunkte mit Datenbankzugriff aus.
    with conn.cursor() as cur:   # Cursor = Objekt zum Ausfuehren von SQL
        cur.execute("SELECT 1")  # einfachste Abfrage: klappt sie, steht die Verbindung
        cur.fetchone()
    return {"status": "ok", "database": "ok"}
