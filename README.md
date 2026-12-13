# du-bist-nicht-allein

Projekt mit zwei Teilen:

| Ordner | Inhalt |
|---|---|
| `backend/` | Python-Backend mit FastAPI und PostgreSQL (HTW-Server `ocean-pg.f4.htw-berlin.de`) |
| `frontend/` | Angular-Frontend |

Alle Befehle für das Backend werden im Ordner `backend/` ausgeführt, alle für das Frontend im Ordner `frontend/`.

## Backend einrichten

Windows (PowerShell):

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Mac (Terminal):

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
# Falls psycopg2 nicht installiert werden kann (fehlendes pg_config):
pip install psycopg2-binary==2.9.13
```

## Datenbank-Passwort hinterlegen

Das Passwort steht nur in der Datei `backend/.pgpass`. Sie ist in `.gitignore` eingetragen und kommt **nie** ins Repo.
Die App liest sie automatisch (siehe `backend/app/config.py`). Die Datei anlegen bzw. bearbeiten:

```
ocean-pg.f4.htw-berlin.de:5432:du_bist_nicht_allein:du_bist_nicht_allein_team:team-passwort
```

Das Passwort des Team-Benutzers `du_bist_nicht_allein_team` gibt es im Team, nicht im Repo.
Enthält es `:` oder `\`, muss davor ein `\` stehen.

Eine andere Datenbank kann über die Umgebungsvariable `DATABASE_URL` gesetzt werden.
Außerhalb des HTW-Netzes ggf. vorher das HTW-VPN verbinden.

## Datenbank-Tabellen anlegen

Das Schema steht in `backend/db/schema.sql`, die Startdaten (Auswahllisten, Kategorien, Keywords, Hilfsangebote) in `backend/db/seed.sql`.
Anlegen bzw. aktualisieren (im Ordner `backend/`, virtuelle Umgebung aktiv):

```bash
python -m scripts.init_db
```

Das Skript lässt sich gefahrlos mehrfach ausführen: Vorhandene Tabellen und Einträge bleiben unverändert.
Neue Keywords oder Kategorien also einfach in `seed.sql` ergänzen und das Skript erneut ausführen.

**Geändertes Schema oder geänderte Antworten?** `init_db` ändert keine bestehenden Tabellen und löscht keine alten Werte. Dann die Datenbank neu aufsetzen:

```bash
python -m scripts.reset_db              # löscht alle Projekt-Tabellen und legt sie neu an
python -m scripts.reset_db --mockdaten  # dazu 250 erfundene Geschichten aus db/mockdaten.sql laden
```

Sind Geschichten gespeichert, bricht `reset_db` ab. Nur mit `--mit-geschichten` werden sie bewusst mitgelöscht.
Achtung: Die Datenbank auf dem HTW-Server teilt sich das ganze Team.

**Tipp für Keywords:** Postgres kürzt Wörter auf ihren Stamm, „verfolgen“ und „Verfolgung“ werden beide zu `verfolg`.
Partizipien wie „verfolgt“ bleiben unverändert. Die Vorschläge vergleichen einzelne Wörter deshalb zusätzlich über den Wortanfang (ab 5 Zeichen), so trifft „verfolgt“ auch „Verfolgung“.
In diesen Fällen trotzdem beide Formen eintragen:
- Partizipien mit „ge-“ („gemobbt“ und „mobben“)
- kurze Stämme unter 5 Zeichen („Hass“ und „Hasskommentare“)

Phrasen mit kleinen Füllwörtern wie „in meinem Namen“ müssen wortgenau im Text stehen.
Den Stamm eines Wortes zeigt: `SELECT to_tsvector('german', 'Wort');`

## API-Überblick

Alle Details (Felder, Beispiele, Ausprobieren) unter http://127.0.0.1:8000/docs.

| Endpunkt | Wofür |
|---|---|
| `GET /options` | Alle Antworten für das Formular. `categories` = Hauptkategorien mit `subcategories`, jeweils mit Glossartext (`description`) |
| `GET /help-offers?category_id=..` | Hilfsangebote zu Kategorien (Unterkategorien bekommen die ihrer Hauptkategorie), spezifische zuerst. Passt keins (z. B. nur „Sonstige“), kommen alle. Jedes Angebot hat `audience` (Zielgruppe, z. B. „Kinder und Jugendliche“, sonst `null`) |
| `POST /stories/check` | Geschichte oder nur eigene Kategorie prüfen (Hinweise + Kategorie-Vorschläge), speichert nichts |
| `POST /stories/anonymize` | Text automatisch anonymisieren (alle Funde außer denen in `keep`), speichert nichts |
| `POST /stories` | Geschichte speichern und veröffentlichen (Mail/Telefon werden immer ersetzt), liefert passende Hilfsangebote und den Lösch-Code |
| `POST /stories/delete` | Geschichte mit `{"delete_code": "..."}` endgültig löschen (404 bei falschem Code) |
| `GET /stories` | Liste mit Vorschau, Filtern und Seiten (`limit`, `offset`), neueste zuerst |
| `GET /stories/cloud` | Alle Punkte für die Wolke in einer Anfrage: nur `id`, Haupt- und Unterkategorien und Datum, kein Text |
| `GET /stories/{id}` | Eine vollständige Geschichte mit allen Angaben (lädt das Frontend erst beim Klick auf einen Punkt) |
| `GET /stats?group_by=..` | Zahlen für die Grafiken, mit denselben Filtern wie `GET /stories` |

Filter für `GET /stories`, `GET /stories/cloud` und `GET /stats`: `category_id`, `platform_id`, `gender_id`, `age_group_id`, `perpetrator_relation_id`, `time_since_id`, `frequency_id`, `only_digital`, `ongoing`, `help_source_id` (Stelle wurde genutzt, also nicht „nicht in Anspruch genommen“).
Mehrere Werte desselben Filters sind ODER-verknüpft (`platform_id=1&platform_id=3`), verschiedene Filter UND-verknüpft.
Selbst eingetragene Kategorien gehören zu der Hauptkategorie, die die Person wählt (`custom_category_parent_id`), oder sind eine neue Hauptkategorie (`null`, öffentlich bis zur Freigabe als „Sonstige“). Gibt es den Namen schon, auch anders geschrieben oder mit einem Tippfehler (z. B. „doxing“ → „Doxxing“), wird die vorhandene Kategorie genommen.

**Kategorien haben zwei Ebenen:** Hauptkategorien (z. B. „Cybermobbing“) und Unterkategorien (z. B. „Beleidigung“), Tabelle `category` mit `parent_id`.
Eine Geschichte kann auf Haupt- und Unterkategorien zeigen, auch auf beides (z. B. „Cybermobbing“ und „Beleidigung“).
In den Antworten steht `categories` für die Hauptkategorien und `subcategories` für die Unterkategorien.
Der Filter `category_id` nimmt beides: Eine Hauptkategorie trifft alle Geschichten ihrer Unterkategorien.
Keywords hängen an den Unterkategorien, Hilfsangebote an den Hauptkategorien.

`group_by` für `GET /stats`: `category` (Hauptkategorien), `subcategory` (Unterkategorien und „Sonstige“, z. B. mit `category_id` nur die von Cybermobbing), `platform`, `gender`, `age_group`, `perpetrator_relation`, `time_since`, `frequency`, `only_digital`, `ongoing`, `help_source` (wie oft genutzt), `help_rating` (Bewertungen; mit `help_source_id` nur für diese Stelle, z. B. „Was hat die Polizei gebracht?“).

Regeln beim Absenden (sonst 422):
- höchstens 3 Plattformen
- beliebig viele Kategorien
- `custom_category_parent_id` muss eine freigegebene Hauptkategorie sein (oder `null` = neue Hauptkategorie)
- `category_ids` nur freigegebene Kategorien (Haupt- und Unterkategorien, auch beides zusammen)
- bei `ongoing: true` kein `time_since_id`
- in `help` jede Stelle nur einmal, als `[{"help_source_id": 6, "help_rating_id": 2}]`

## Ablauf im Frontend (Geschichte teilen)

| Schritt | Endpunkt |
|---|---|
| 0. Formular laden | `GET /options`: Auswahlwerte für Alter, Geschlecht, Plattformen usw. |
| 1. Geschichte schreiben → „Weiter“ | `POST /stories/check` mit `{"text": "..."}`. `findings` enthält Typ, Text und Position (`start`/`end`) zum Hervorheben, `warnings` die Hinweistexte. |
| 2a. Person ändert den Text → „Weiter“ | wieder `POST /stories/check` (beliebig oft) |
| 2b. Person ändert nicht → automatisch anonymisieren | `POST /stories/anonymize` mit `{"text": "...", "keep": ["Hoffnung"]}`. In `keep` stehen Funde, die die Person als Fehlalarm abgewählt hat. Den neuen `text` vor dem Weitergehen anzeigen. |
| 3. Kategorien wählen | Vorschläge stehen in `suggested_categories` der letzten `/stories/check`-Antwort. Vorgeschlagen werden Unterkategorien, jeweils mit `parent` (Hauptkategorie). Platzhalter wie `[PERSON]` stören die Vorschläge nicht. Alle Kategorien kommen aus `GET /options`. |
| 3b. Eigene Kategorie → „Weiter“ | `POST /stories/check` mit nur `{"custom_category": "..."}`. Steht darin z. B. ein Name, kommt der Hinweis `custom_category_pii`. |
| 4. Hilfsangebote | `GET /help-offers?category_id=1&category_id=4`. Bei nur eigener Kategorie ohne Parameter aufrufen, dann kommen alle. |
| 5. „Absenden“ | `POST /stories` mit Text, Antworten, `category_ids`, `custom_category` und `custom_category_parent_id`. Die Geschichte ist sofort veröffentlicht. |
| 6. Danke-Seite | Den `delete_code` aus der Antwort **deutlich anzeigen** (z. B. mit „Kopieren“-Knopf). Er kommt nur dieses eine Mal, die Datenbank kennt nur seinen Hash. |
| Später: Geschichte löschen | `POST /stories/delete` mit `{"delete_code": "K7QX-M2PA-9RTE-HW4C"}`. Groß-/Kleinschreibung und Bindestriche sind egal. |

## Prüfmodul (Anonymisierung) und Tests

`POST /stories/check` prüft eine Geschichte vor dem Veröffentlichen und speichert nichts:
- **Hinweise** auf Namen, Orte, Organisationen (spaCy-Modell `de_core_news_md`) sowie Mailadressen, Telefonnummern, Links und @Handles
- **Kategorie-Vorschläge** über die Postgres-Volltextsuche, jeweils mit den Keywords, die getroffen haben

`POST /stories/anonymize` ersetzt auf Wunsch alle Funde (z. B. durch `[PERSON]`, `[ORT]`), außer den abgewählten.
Beim Speichern werden zusätzlich immer Mailadressen und Telefonnummern ersetzt, auch wenn das Frontend den Anonymisieren-Schritt überspringt.

Das Sprachmodell steht in `requirements.txt` (ca. 50 MB). Nach einem `git pull` deshalb einmal erneut installieren:

```bash
pip install -r requirements.txt
```

Fehlt das Modell, startet die App trotzdem. Dann werden nur Namen und Orte nicht erkannt, und `/stories/check` meldet `"ner_available": false`.

Tests ausführen (im Ordner `backend/`):

```bash
python -m pytest
```

## Backend starten

Windows (PowerShell):

```powershell
cd backend
.\.venv\Scripts\Activate.ps1
uvicorn app.main:app --reload
```

- Health-Check: http://127.0.0.1:8000/health
- API-Doku: http://127.0.0.1:8000/docs

### Mac: Schritt für Schritt

1. **Terminal öffnen**: `Cmd + Leertaste`, „Terminal“ eingeben, Enter.
   (Oder in PyCharm unten auf den Reiter „Terminal“ klicken.)

2. **In den Backend-Ordner wechseln** (Pfad an den eigenen Speicherort anpassen):

   ```bash
   cd ~/Desktop/HTW/2_Jahr/WiSe26_27/DataScience/du_bist_nicht_allein/backend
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
| `command not found: uvicorn` | Schritt 3 vergessen oder nicht im Ordner `backend/`, Schritt 2 und 3, wiederholen |
| `No such file or directory` oder `Could not import module "app.main"` | Falscher Ordner, Schritt 2 wiederholen |
| `/health` meldet einen Datenbankfehler | VPN prüfen (Schritt 4) und prüfen, ob die `.pgpass` im Ordner `backend/` liegt |
| `Address already in use` | Der Server läuft schon in einem anderen Terminal. Dort mit `Ctrl + C` beenden |

## Frontend einrichten und starten

Voraussetzung: [Node.js](https://nodejs.org) (LTS-Version) ist installiert. Die Angular CLI ist im Projekt enthalten und muss nicht global installiert werden.

Einmalig (und nach jeder Änderung an `package.json`) die Pakete installieren:

```bash
cd frontend
npm install
```

Entwicklungsserver starten:

```bash
cd frontend
npm start
```

Das Frontend läuft dann unter http://localhost:4200 und lädt bei Änderungen automatisch neu. Beenden mit `Ctrl + C`.
Backend und Frontend laufen in zwei getrennten Terminals.

Das Frontend holt alle Daten vom Backend unter `http://localhost:8000` (siehe `frontend/src/app/api.ts`, Wert `API_URL`).
Läuft das Backend nicht, zeigt die Wolke gekennzeichnete Beispiele, und der Dialog „Geschichte teilen“ meldet, dass keine Verbindung besteht.

Frontend-Tests (ohne Backend, die Antworten werden im Test vorgegeben):

```bash
cd frontend
npx ng test --watch=false
```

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
   - **CA file**: die Zertifikatsliste von certifi aus der eigenen `backend/.venv`. Den Pfad zeigt dieser Befehl an (im Ordner `backend/`, virtuelle Umgebung vorher aktivieren):

     ```bash
     python -c "import certifi; print(certifi.where())"
     ```

     Auf dem Mac sieht er ungefähr so aus: `…/du_bist_nicht_allein/backend/.venv/lib/python3.15/site-packages/certifi/cacert.pem`

6. **Verbindung testen**: unten auf **Test Connection** klicken. Bei „Succeeded“ mit **OK** speichern.
   Außerhalb des HTW-Netzes vorher das HTW-VPN verbinden.

7. **Tabellen ansehen**: im Database-Fenster `du_bist_nicht_allein` → `schemas` → `public` → `tables` aufklappen. Doppelklick auf eine Tabelle zeigt die Daten.
   Fehlt das Schema: Rechtsklick auf die Verbindung → **Properties** → Reiter **Schemas** → `public` anhaken.

Hinweise:
- Das Passwort speichert die IDE im Schlüsselbund des Betriebssystems. Die Verbindungseinstellungen liegen in `.idea/dataSources.xml`. `.idea` steht in der `.gitignore`, es kommt also nichts davon ins Repo.
- Scheitert **Test Connection** mit einem SSL-Fehler, testweise den Mode auf `Require` stellen.
