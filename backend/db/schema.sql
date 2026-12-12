-- Datenbankschema fuer "du bist nicht allein".
-- Mehrfach ausfuehrbar (IF NOT EXISTS). Ausfuehren mit: python -m scripts.init_db

-- ---------------------------------------------------------------------------
-- Lookup-Tabellen fuer die Single-Choice-Fragen im Formular
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gender (
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS age_group (
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS perpetrator_relation (
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS time_since (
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
    -- Text zerlegt in deutsche Wortstaemme ("verfolgen"/"Verfolgung" -> verfolg;
    -- Partizipien wie "verfolgt" bleiben unveraendert).
    -- Wird von Postgres automatisch berechnet; Grundlage fuer Volltextsuche + Kategorie-Vorschlaege
    search_vector            TSVECTOR GENERATED ALWAYS AS (to_tsvector('german', text)) STORED,
    gender_id                INT REFERENCES gender(id),
    age_group_id             INT REFERENCES age_group(id),
    perpetrator_relation_id  INT REFERENCES perpetrator_relation(id),
    only_digital             BOOLEAN,
    time_since_id            INT REFERENCES time_since(id),
    -- Vorbereitung fuer spaetere menschliche Moderation; im Prototyp sofort 'published'
    status                   VARCHAR(20) NOT NULL DEFAULT 'published'
                             CHECK (status IN ('pending', 'published', 'rejected')),
    -- Nur das Datum, keine Uhrzeit: ein genauer Zeitstempel koennte zusammen mit
    -- Alter/Geschlecht/Beziehung Personen identifizierbar machen
    created_on               DATE NOT NULL DEFAULT current_date
);

-- GIN-Index: macht die Volltextsuche auf search_vector schnell
CREATE INDEX IF NOT EXISTS story_search_idx ON story USING GIN (search_vector);
-- Indizes fuer die Filter der Grafiken
CREATE INDEX IF NOT EXISTS story_gender_idx       ON story (gender_id);
CREATE INDEX IF NOT EXISTS story_age_group_idx    ON story (age_group_id);
CREATE INDEX IF NOT EXISTS story_relation_idx     ON story (perpetrator_relation_id);
CREATE INDEX IF NOT EXISTS story_time_since_idx   ON story (time_since_id);

-- ---------------------------------------------------------------------------
-- Arten digitaler Gewalt (Kategorien)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS category (
    id            SERIAL PRIMARY KEY,
    name          VARCHAR(100) NOT NULL UNIQUE,
    -- true = von einer Person beim Teilen neu angelegt
    user_created  BOOLEAN NOT NULL DEFAULT false,
    -- false = oeffentlich als "Sonstige" angezeigt (eigene Kategorien bis zu einer Freigabe)
    approved      BOOLEAN NOT NULL DEFAULT true
);

-- Verhindert Dubletten unabhaengig von Gross-/Kleinschreibung:
-- "cyberstalking" darf nicht neben "Cyberstalking" angelegt werden
CREATE UNIQUE INDEX IF NOT EXISTS category_name_lower_idx ON category (lower(name));

CREATE TABLE IF NOT EXISTS story_category (
    story_id     INT NOT NULL REFERENCES story(id) ON DELETE CASCADE,
    category_id  INT NOT NULL REFERENCES category(id),
    -- true = die Volltextsuche hat diese Kategorie vorgeschlagen (zur Auswertung der Keywords)
    suggested    BOOLEAN NOT NULL DEFAULT false,
    PRIMARY KEY (story_id, category_id)
);

-- Der Primaerschluessel deckt story_id ab; fuer "alle Geschichten einer Kategorie" extra Index
CREATE INDEX IF NOT EXISTS story_category_category_idx ON story_category (category_id);

-- Keywords fuer die Volltextsuche. Darf auch eine Phrase sein, z. B. "Standort geteilt"
CREATE TABLE IF NOT EXISTS keyword (
    id           SERIAL PRIMARY KEY,
    category_id  INT NOT NULL REFERENCES category(id) ON DELETE CASCADE,
    word         VARCHAR(100) NOT NULL,
    UNIQUE (category_id, word)
);

-- ---------------------------------------------------------------------------
-- Hilfsangebote (werden nach dem Teilen passend zur Kategorie angezeigt)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS help_offer (
    id           SERIAL PRIMARY KEY,
    name         VARCHAR(200) NOT NULL UNIQUE,
    url          TEXT NOT NULL,
    description  TEXT
);

CREATE TABLE IF NOT EXISTS category_help_offer (
    category_id    INT NOT NULL REFERENCES category(id) ON DELETE CASCADE,
    help_offer_id  INT NOT NULL REFERENCES help_offer(id) ON DELETE CASCADE,
    PRIMARY KEY (category_id, help_offer_id)
);

-- ---------------------------------------------------------------------------
-- "Hast du dir Hilfe geholt?" (Mehrfachauswahl)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS help_source (
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS story_help_source (
    story_id        INT NOT NULL REFERENCES story(id) ON DELETE CASCADE,
    help_source_id  INT NOT NULL REFERENCES help_source(id),
    PRIMARY KEY (story_id, help_source_id)
);

-- ---------------------------------------------------------------------------
-- Plattformen, auf denen die Gewalt passiert ist (Mehrfachauswahl)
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
