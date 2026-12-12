"""Setzt die Datenbank neu auf: loescht ALLE Projekt-Tabellen und legt sie neu an.

Noetig, wenn sich schema.sql oder die Antworten in seed.sql geaendert haben
(init_db aendert keine bestehenden Tabellen und loescht keine alten Werte).

Aufruf (im Ordner backend/, virtuelle Umgebung aktiv):
    python -m scripts.reset_db                     # bricht ab, sobald Geschichten existieren
    python -m scripts.reset_db --mockdaten         # danach Mockdaten aus db/mockdaten.sql laden
    python -m scripts.reset_db --mit-geschichten   # loescht auch vorhandene Geschichten (Vorsicht!)
"""
import argparse
import sys

import psycopg2

from app.config import DATABASE_URL
from scripts.init_db import DB_DIR, SQL_FILES, TABLES, print_counts, run_sql_files

MOCK_FILE = "mockdaten.sql"


def count_stories(conn) -> int:
    """Anzahl gespeicherter Geschichten; 0, wenn es die Tabelle noch nicht gibt."""
    with conn, conn.cursor() as cur:
        cur.execute("SELECT to_regclass('story') IS NOT NULL")
        if not cur.fetchone()[0]:
            return 0
        cur.execute("SELECT count(*) FROM story")
        return cur.fetchone()[0]


def main() -> None:
    parser = argparse.ArgumentParser(description="Datenbank neu aufsetzen")
    parser.add_argument("--mit-geschichten", action="store_true",
                        help="auch vorhandene Geschichten loeschen (sonst Abbruch)")
    parser.add_argument("--mockdaten", action="store_true",
                        help=f"danach db/{MOCK_FILE} laden")
    args = parser.parse_args()

    conn = psycopg2.connect(DATABASE_URL)
    try:
        # Sperre: echte Geschichten nie aus Versehen loeschen
        stories = count_stories(conn)
        if stories and not args.mit_geschichten:
            print(f"Abbruch: Es sind {stories} Geschichten gespeichert. "
                  "Zum Loeschen bewusst --mit-geschichten angeben.")
            sys.exit(1)

        # Loeschen und neu anlegen in EINER Transaktion: bei einem Fehler bleibt alles wie vorher
        with conn, conn.cursor() as cur:
            # CASCADE entfernt auch Fremdschluessel zwischen den Tabellen; Namen sind fest im Code
            cur.execute("DROP TABLE IF EXISTS " + ", ".join(TABLES) + " CASCADE")
            print(f"{len(TABLES)} Tabellen geloescht ({stories} Geschichten)")
            for name in SQL_FILES:
                cur.execute((DB_DIR / name).read_text(encoding="utf-8"))
                print(f"{name} ausgefuehrt")

        if args.mockdaten:
            run_sql_files(conn, [MOCK_FILE])

        print_counts(conn)
    finally:
        conn.close()


if __name__ == "__main__":
    main()
