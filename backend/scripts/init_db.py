"""Legt fehlende Tabellen an und fuellt die Startdaten ein.

Aufruf (im Ordner backend/, virtuelle Umgebung aktiv):
    python -m scripts.init_db

Mehrfach ausfuehrbar: vorhandene Tabellen und Eintraege bleiben unveraendert.
Achtung: aendert KEINE bestehende Tabelle. Fuer ein geaendertes Schema: python -m scripts.reset_db
"""
from pathlib import Path

import psycopg2
from psycopg2.extensions import connection

from app.config import DATABASE_URL  # gleiche Verbindung wie die App (.pgpass, SSL)

# Ordner mit den SQL-Dateien (backend/db/)
DB_DIR = Path(__file__).resolve().parent.parent / "db"

# Reihenfolge wichtig: erst Tabellen anlegen, dann Daten einfuegen
SQL_FILES = ["schema.sql", "seed.sql"]

# Alle Tabellen des Projekts (Anzahl wird am Ende angezeigt, reset_db loescht genau diese)
TABLES = [
    "gender", "age_group", "perpetrator_relation", "time_since", "frequency",
    "help_source", "help_rating", "platform",
    "category", "keyword", "help_offer", "category_help_offer",
    "story", "story_category", "story_help_source", "story_platform",
]


def run_sql_files(conn: connection, names: list[str]) -> None:
    """Fuehrt SQL-Dateien aus db/ nacheinander in EINER Transaktion aus (Fehler -> alles zurueck)."""
    with conn, conn.cursor() as cur:
        for name in names:
            cur.execute((DB_DIR / name).read_text(encoding="utf-8"))  # mehrere Befehle auf einmal
            print(f"{name} ausgefuehrt")


def print_counts(conn: connection) -> None:
    """Kontrolle: Anzahl Eintraege pro Tabelle ausgeben."""
    with conn.cursor() as cur:
        for table in TABLES:
            cur.execute(f"SELECT count(*) FROM {table}")  # Tabellennamen sind fest, keine Nutzereingabe
            print(f"  {table:<22} {cur.fetchone()[0]:>4} Eintraege")


def main() -> None:
    conn = psycopg2.connect(DATABASE_URL)
    try:
        run_sql_files(conn, SQL_FILES)
        print_counts(conn)
    finally:
        conn.close()


if __name__ == "__main__":
    main()
