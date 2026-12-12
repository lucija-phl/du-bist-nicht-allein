# Zentrale Einstellungen der App (v. a. die Datenbank-Verbindung).
import os
from pathlib import Path

import certifi  # liefert eine Liste vertrauenswuerdiger SSL-Zertifizierungsstellen

# Projektordner (eine Ebene ueber app/), damit Pfade auf jedem Rechner stimmen
PROJECT_ROOT = Path(__file__).resolve().parent.parent

# Passwort-Datei NUR fuer dieses Projekt (steht in .gitignore, kommt nie ins Repo).
# Format, eine Zeile:  server:port:datenbank:benutzer:passwort
PASSFILE = PROJECT_ROOT / ".pgpass"

# Verbindung zur PostgreSQL-Datenbank.
# - Das Passwort steht bewusst NICHT in der URL: ueber "passfile" liest libpq es
#   aus der projekteigenen .pgpass-Datei.
# - SSL: Das Server-Zertifikat wird streng geprueft (verify-full). Wir nutzen die
#   Liste von certifi, weil "sslrootcert=system" unter Windows nicht funktioniert.
# - as_posix() schreibt Pfade mit "/" statt "\", das ist in einer URL sicherer.
DEFAULT_DATABASE_URL = (
    "postgresql://du_bist_nicht_allein_team@ocean-pg.f4.htw-berlin.de:5432/du_bist_nicht_allein"
    f"?sslmode=verify-full&sslrootcert={Path(certifi.where()).as_posix()}"
    f"&passfile={PASSFILE.as_posix()}"
)

# Ueber die Umgebungsvariable DATABASE_URL kann man eine andere DB waehlen (z. B. zum Testen)
DATABASE_URL = os.environ.get("DATABASE_URL", DEFAULT_DATABASE_URL)

# Adressen, von denen der Browser das Backend aufrufen darf (CORS).
# Standard: das Angular-Frontend im Entwicklungsmodus. Mehrere mit Komma trennen.
CORS_ORIGINS = os.environ.get("CORS_ORIGINS", "http://localhost:4200").split(",")
