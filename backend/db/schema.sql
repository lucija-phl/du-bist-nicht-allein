-- Datenbankschema fuer "du bist nicht allein". Fragen und Antworten wie im Formular.
-- Neu anlegen (loescht alles!): python -m scripts.reset_db
-- Nur fehlende Tabellen anlegen: python -m scripts.init_db (IF NOT EXISTS aendert keine bestehende Tabelle)

-- ---------------------------------------------------------------------------
-- Lookup-Tabellen fuer die Fragen mit einer Antwort (Reihenfolge der ids = Reihenfolge im Formular)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gender (                -- "Wie identifizierst du dich?"
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS age_group (             -- "Wie alt bist du?"
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS perpetrator_relation (  -- "Kennst du die Taeter*innen persoenlich?"
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS time_since (            -- "Wie lang liegt deine Erfahrung zurueck?"
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS frequency (             -- "Mit welcher Frequenz traten/treten die Uebergriffe auf?"
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(30) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------------
-- Geschichte
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS story (
    id                       SERIAL PRIMARY KEY,
    -- Laenge begrenzt: mind. 20 Zeichen (kein Spam), max. 5000 Zeichen
    text                     TEXT NOT NULL CHECK (char_length(text) BETWEEN 20 AND 5000),
    -- Text zerlegt in deutsche Wortstaemme, von Postgres automatisch berechnet.
    -- Grundlage fuer die Kategorie-Vorschlaege (app/services/categorize.py)
    search_vector            TSVECTOR GENERATED ALWAYS AS (to_tsvector('german', text)) STORED,
    gender_id                INT REFERENCES gender(id),
    age_group_id             INT REFERENCES age_group(id),
    perpetrator_relation_id  INT REFERENCES perpetrator_relation(id),
    -- "Hat sich dein Erlebnis auf den digitalen Raum begrenzt?" (false = auch analoge Gewalt)
    only_digital             BOOLEAN,
    -- "Liegt deine Erfahrung in der Vergangenheit oder dauert sie noch an?" (true = dauert an)
    ongoing                  BOOLEAN,
    time_since_id            INT REFERENCES time_since(id),
    frequency_id             INT REFERENCES frequency(id),
    -- Vorbereitung fuer spaetere menschliche Moderation; im Prototyp sofort 'published'
    status                   VARCHAR(20) NOT NULL DEFAULT 'published'
                             CHECK (status IN ('pending', 'published', 'rejected')),
    -- Nur das Datum, keine Uhrzeit: ein genauer Zeitstempel koennte zusammen mit
    -- Alter/Geschlecht/Beziehung Personen identifizierbar machen
    created_on               DATE NOT NULL DEFAULT current_date,
    -- SHA-256 des Loesch-Codes (der Code selbst wird nie gespeichert). NULL = kein Code (z. B. Mockdaten)
    delete_code_hash         CHAR(64) UNIQUE,
    -- "Wie lang liegt sie zurueck?" wird nur gefragt, wenn die Erfahrung vorbei ist
    CONSTRAINT story_time_since_only_past CHECK (NOT (ongoing AND time_since_id IS NOT NULL))
);

-- GIN-Index: macht die Volltextsuche auf search_vector schnell
CREATE INDEX IF NOT EXISTS story_search_idx ON story USING GIN (search_vector);
-- Indizes fuer die Filter der Grafiken
CREATE INDEX IF NOT EXISTS story_gender_idx       ON story (gender_id);
CREATE INDEX IF NOT EXISTS story_age_group_idx    ON story (age_group_id);
CREATE INDEX IF NOT EXISTS story_relation_idx     ON story (perpetrator_relation_id);
CREATE INDEX IF NOT EXISTS story_time_since_idx   ON story (time_since_id);
CREATE INDEX IF NOT EXISTS story_frequency_idx    ON story (frequency_id);

-- ---------------------------------------------------------------------------
-- Arten digitaler Gewalt (Kategorien), max. 3 pro Geschichte (prueft das Backend)
-- Zwei Ebenen: Hauptkategorien (parent_id NULL, z. B. "Cybermobbing") und
-- Unterkategorien (parent_id = Hauptkategorie, z. B. "Beleidigung").
-- Geschichten zeigen auf Haupt- und/oder Unterkategorien (beides waehlbar).
-- Eigene Kategorien haengen unter "Sonstige".
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS category (
    id            SERIAL PRIMARY KEY,
    name          VARCHAR(100) NOT NULL UNIQUE,
    -- NULL = Hauptkategorie; nur eine Ebene tief (Unterkategorien haben keine Unterkategorien)
    parent_id     INT REFERENCES category(id) ON DELETE CASCADE,
    -- Glossar-Erklaerung; wird nur hier in der DB gepflegt (seed.sql), nie vom Frontend
    description   TEXT,
    -- true = von einer Person beim Teilen neu angelegt
    user_created  BOOLEAN NOT NULL DEFAULT false,
    -- false = oeffentlich als "Sonstige" angezeigt (eigene Kategorien bis zu einer Freigabe)
    approved      BOOLEAN NOT NULL DEFAULT true
);

-- Verhindert Dubletten unabhaengig von Gross-/Kleinschreibung:
-- "cybermobbing" darf nicht neben "Cybermobbing" angelegt werden
CREATE UNIQUE INDEX IF NOT EXISTS category_name_lower_idx ON category (lower(name));
-- Fuer "alle Unterkategorien einer Hauptkategorie"
CREATE INDEX IF NOT EXISTS category_parent_idx ON category (parent_id);

CREATE TABLE IF NOT EXISTS story_category (
    story_id     INT NOT NULL REFERENCES story(id) ON DELETE CASCADE,
    category_id  INT NOT NULL REFERENCES category(id),
    -- Haupt- oder Unterkategorie (oder eine eigene Kategorie)
    -- true = die Volltextsuche hat diese Kategorie vorgeschlagen (zur Auswertung der Keywords)
    suggested    BOOLEAN NOT NULL DEFAULT false,
    PRIMARY KEY (story_id, category_id)
);

-- Der Primaerschluessel deckt story_id ab; fuer "alle Geschichten einer Kategorie" extra Index
CREATE INDEX IF NOT EXISTS story_category_category_idx ON story_category (category_id);

-- Keywords fuer die Kategorie-Vorschlaege (an Unterkategorien). Darf auch eine Phrase sein, z. B. "Standort geteilt"
CREATE TABLE IF NOT EXISTS keyword (
    id           SERIAL PRIMARY KEY,
    category_id  INT NOT NULL REFERENCES category(id) ON DELETE CASCADE,
    word         VARCHAR(100) NOT NULL,
    UNIQUE (category_id, word)
);

-- ---------------------------------------------------------------------------
-- Hilfsangebote (werden passend zur Kategorie angezeigt; zugeordnet zu Hauptkategorien)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS help_offer (
    id           SERIAL PRIMARY KEY,
    name         VARCHAR(200) NOT NULL UNIQUE,
    url          TEXT NOT NULL,
    description  TEXT,
    -- Zielgruppe, z. B. 'Kinder und Jugendliche', 'Eltern' oder 'Erwachsene'; NULL = fuer alle
    audience     VARCHAR(50)
);
-- fuer Datenbanken von vor der Spalte audience (CREATE TABLE IF NOT EXISTS aendert nichts)
ALTER TABLE help_offer ADD COLUMN IF NOT EXISTS audience VARCHAR(50);

CREATE TABLE IF NOT EXISTS category_help_offer (
    category_id    INT NOT NULL REFERENCES category(id) ON DELETE CASCADE,
    help_offer_id  INT NOT NULL REFERENCES help_offer(id) ON DELETE CASCADE,
    PRIMARY KEY (category_id, help_offer_id)
);

-- ---------------------------------------------------------------------------
-- "Welche Hilfe hast du in Anspruch genommen und was hat dir geholfen?"
-- Tabelle im Formular: pro Hilfe-Stelle genau eine Bewertung
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS help_source (   -- Zeilen: Familie, Polizei, ...
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS help_rating (   -- Spalten: hat geholfen, hat nicht geholfen, ...
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS story_help_source (
    story_id        INT NOT NULL REFERENCES story(id) ON DELETE CASCADE,
    help_source_id  INT NOT NULL REFERENCES help_source(id),
    help_rating_id  INT NOT NULL REFERENCES help_rating(id),
    PRIMARY KEY (story_id, help_source_id)   -- jede Stelle nur einmal pro Geschichte
);

-- ---------------------------------------------------------------------------
-- Plattformen, auf denen die Gewalt passiert ist (max. 3, prueft das Backend)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS platform (
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS story_platform (
    story_id     INT NOT NULL REFERENCES story(id) ON DELETE CASCADE,
    platform_id  INT NOT NULL REFERENCES platform(id),
    PRIMARY KEY (story_id, platform_id)
);

-- Fuer den Filter "alle Geschichten auf Plattform X" (wie bei story_category)
CREATE INDEX IF NOT EXISTS story_platform_platform_idx ON story_platform (platform_id);
