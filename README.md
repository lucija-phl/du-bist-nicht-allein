# du-bist-nicht-allein

Backend mit FastAPI und PostgreSQL (HTW-Server `ocean-pg.f4.htw-berlin.de`).

## Einrichten

Windows (PowerShell):

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Mac (Terminal):

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
# Falls psycopg2 nicht installiert werden kann (fehlendes pg_config):
pip install psycopg2-binary==2.9.13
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

Windows (PowerShell):

```powershell
.\.venv\Scripts\Activate.ps1
uvicorn app.main:app --reload
```

- Health-Check: http://127.0.0.1:8000/health
- API-Doku: http://127.0.0.1:8000/docs

### Mac: Schritt für Schritt

1. **Terminal öffnen**: `Cmd + Leertaste`, „Terminal“ eingeben, Enter.
   (Oder in PyCharm unten auf den Reiter „Terminal“ klicken.)

2. **In den Projektordner wechseln** (Pfad an den eigenen Speicherort anpassen):

   ```bash
   cd ~/Desktop/HTW/2_Jahr/WiSe26_27/DataScience/du_bist_nicht_allein
   ```

3. **Virtuelle Umgebung aktivieren**:

   ```bash
   source .venv/bin/activate
   ```

   Danach steht `(.venv)` vorne in der Zeile. Das heißt, es hat geklappt.

4. **HTW-VPN verbinden** (nur außerhalb des HTW-Netzes). Ohne VPN erreicht die App die Datenbank nicht.

5. **Server starten**:

   ```bash
   uvicorn app.main:app --reload
   ```

   Wenn alles klappt, erscheint `Uvicorn running on http://127.0.0.1:8000`.

6. **Im Browser öffnen**:
   - http://127.0.0.1:8000/health zeigt, ob die Datenbankverbindung steht
   - http://127.0.0.1:8000/docs zeigt die API-Doku, dort lassen sich die Endpunkte ausprobieren

7. **Server beenden**: ins Terminal klicken und `Ctrl + C` drücken.

### Wenn etwas nicht klappt (Mac)

| Meldung | Lösung |
|---|---|
| `command not found: uvicorn` | Schritt 3 vergessen, also `source .venv/bin/activate` ausführen |
| `No such file or directory` | Falscher Ordner, Schritt 2 wiederholen |
| `/health` meldet einen Datenbankfehler | VPN prüfen (Schritt 4) und prüfen, ob die `.pgpass` im Projektordner liegt |
| `Address already in use` | Der Server läuft schon in einem anderen Terminal. Dort mit `Ctrl + C` beenden |

## Datenbank in der IDE ansehen (IntelliJ IDEA Ultimate / PyCharm Professional)

Damit lassen sich die Tabellen direkt in der Seitenleiste der IDE ansehen.
Das Datenbank-Fenster gibt es nur in IntelliJ IDEA Ultimate und PyCharm Professional.

1. **Datenbank-Fenster öffnen**: rechts in der Seitenleiste auf **Database** (Zylinder-Symbol) klicken.
   Falls nicht sichtbar: Menü **View → Tool Windows → Database**.

2. **Neue Verbindung anlegen**: im Database-Fenster auf **+** → **Data Source** → **PostgreSQL** klicken.

3. **Reiter „General“ ausfüllen**:

   | Feld | Wert |
   |---|---|
   | Host | `ocean-pg.f4.htw-berlin.de` |
   | Port | `5432` |
   | Authentication | User & Password |
   | User | `du_bist_nicht_allein_team` |
   | Password | Team-Passwort (letzter Teil der Zeile in der eigenen `.pgpass`) |
   | Save | Forever |
   | Database | `du_bist_nicht_allein` |

4. **Treiber laden**: steht unten „Download missing driver files“, darauf klicken.

5. **Reiter „SSH/SSL“: SSL einschalten** (wie in der App):
   - Haken bei **Use SSL**
   - **Mode**: `Verify full`
   - **CA file**: die Zertifikatsliste von certifi aus der eigenen `.venv`. Den Pfad zeigt dieser Befehl an (virtuelle Umgebung vorher aktivieren):

     ```bash
     python -c "import certifi; print(certifi.where())"
     ```

     Auf dem Mac sieht er ungefähr so aus: `…/du_bist_nicht_allein/.venv/lib/python3.15/site-packages/certifi/cacert.pem`

6. **Verbindung testen**: unten auf **Test Connection** klicken. Bei „Succeeded“ mit **OK** speichern.
   Außerhalb des HTW-Netzes vorher das HTW-VPN verbinden.

7. **Tabellen ansehen**: im Database-Fenster `du_bist_nicht_allein` → `schemas` → `public` → `tables` aufklappen. Doppelklick auf eine Tabelle zeigt die Daten.
   Fehlt das Schema: Rechtsklick auf die Verbindung → **Properties** → Reiter **Schemas** → `public` anhaken.

Hinweise:
- Das Passwort speichert die IDE im Schlüsselbund des Betriebssystems. Die Verbindungseinstellungen liegen in `.idea/dataSources.xml`. `.idea` steht in der `.gitignore`, es kommt also nichts davon ins Repo.
- Scheitert **Test Connection** mit einem SSL-Fehler, testweise den Mode auf `Require` stellen.
