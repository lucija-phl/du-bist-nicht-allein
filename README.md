# du-bist-nicht-allein

Backend mit FastAPI und PostgreSQL (HTW-Server `ocean-pg.f4.htw-berlin.de`).

## Einrichten

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

## Datenbank-Passwort hinterlegen

Das Passwort steht nur in der Datei `.pgpass` im Projektordner. Sie ist in `.gitignore` eingetragen und kommt **nie** ins Repo.
Die App liest sie automatisch (siehe `app/config.py`). Die Datei anlegen bzw. bearbeiten:

```
ocean-pg.f4.htw-berlin.de:5432:du_bist_nicht_allein:du_bist_nicht_allein_team:team-passwort
```

Das Passwort des Team-Benutzers `du_bist_nicht_allein_team` gibt es im Team, nicht im Repo.
Enthält es `:` oder `\`, muss davor ein `\` stehen.

Eine andere Datenbank kann über die Umgebungsvariable `DATABASE_URL` gesetzt werden.
Außerhalb des HTW-Netzes ggf. vorher das HTW-VPN verbinden.

## Starten

```powershell
uvicorn app.main:app --reload
```

- Health-Check: http://127.0.0.1:8000/health
- API-Doku: http://127.0.0.1:8000/docs
