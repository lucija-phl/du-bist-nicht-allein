"""Legt die Tabellen an und fuellt die Startdaten ein.

Aufruf (im Ordner backend/, virtuelle Umgebung aktiv):
    python -m scripts.init_db

Mehrfach ausfuehrbar: vorhandene Tabellen und Eintraege bleiben unveraendert.
"""
from pathlib import Path

import psycopg2

from app.config import DATABASE_URL  # gleiche Verbindung wie die App (.pgpass, SSL)

# Ordner mit den SQL-Dateien (backend/db/)
DB_DIR = Path(__file__).resolve().parent.parent / "db"

# Reihenfolge wichtig: erst Tabellen anlegen, dann Daten einfuegen
SQL_FILES = ["schema.sql", "seed.sql"]

# Tabellen, deren Anzahl Eintraege am Ende angezeigt wird
TABLES = [
    "gender", "age_group", "perpetrator_relation", "time_since", "help_source", "platform",
    "category", "keyword", "help_offer", "category_help_offer",
    "story", "story_category", "story_help_source", "story_platform",
]


def main() -> None:
    conn = psycopg2.connect(DATABASE_URL)
    try:
        # "with conn": alles in EINER Transaktion -> bei einem Fehler wird alles zurueckgerollt
        with conn, conn.cursor() as cur:
            for name in SQL_FILES:
                sql = (DB_DIR / name).read_text(encoding="utf-8")
                cur.execute(sql)  # psycopg2 kann mehrere SQL-Befehle auf einmal ausfuehren
                print(f"{name} ausgefuehrt")

        # Kontrolle: Anzahl Eintraege pro Tabelle ausgeben
        with conn.cursor() as cur:
            for table in TABLES:
                cur.execute(f"SELECT count(*) FROM {table}")  # Tabellennamen sind fest, keine Nutzereingabe
                print(f"  {table:<22} {cur.fetchone()[0]:>4} Eintraege")
    finally:
        conn.close()


if __name__ == "__main__":
    main()
