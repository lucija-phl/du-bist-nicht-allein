-- Startdaten fuer "du bist nicht allein".
-- Mehrfach ausfuehrbar: ON CONFLICT DO NOTHING ueberspringt vorhandene Eintraege.
-- ACHTUNG: Alle Werte sind Vorschlaege und muessen vom Team geprueft/ergaenzt werden.

-- ---------------------------------------------------------------------------
-- Lookup-Werte (Reihenfolge = Reihenfolge im Formular bzw. in den Grafiken)
-- ---------------------------------------------------------------------------
INSERT INTO gender (name) VALUES
    ('weiblich'), ('männlich'), ('nicht-binär'), ('anderes'), ('keine Angabe')
ON CONFLICT DO NOTHING;

INSERT INTO age_group (name) VALUES
    ('unter 18'), ('18–24'), ('25–34'), ('35–44'), ('45–54'), ('55+'), ('keine Angabe')
ON CONFLICT DO NOTHING;

INSERT INTO perpetrator_relation (name) VALUES
    ('Ex-Partner:in'), ('Partner:in'), ('Familienmitglied'), ('Freund:in / Bekannte:r'),
    ('Kolleg:in / Mitschüler:in'), ('unbekannte Person'), ('mehrere Personen'), ('keine Angabe')
ON CONFLICT DO NOTHING;

INSERT INTO time_since (name) VALUES
    ('weniger als 1 Monat'), ('1–6 Monate'), ('6–12 Monate'), ('1–3 Jahre'), ('mehr als 3 Jahre')
ON CONFLICT DO NOTHING;

INSERT INTO help_source (name) VALUES
    ('Freund:innen / Familie'), ('Beratungsstelle'), ('Polizei'), ('Anwalt / Anwältin'),
    ('Meldung bei der Plattform'), ('Therapie'), ('keine Hilfe geholt')
ON CONFLICT DO NOTHING;

-- Plattformen (Mehrfachauswahl); Sammelwerte statt jeder einzelnen App
INSERT INTO platform (name) VALUES
    ('Instagram'), ('TikTok'), ('WhatsApp'), ('Snapchat'), ('Facebook'), ('X (Twitter)'),
    ('YouTube'), ('Telegram'), ('Discord'), ('Reddit'), ('Dating-App'), ('Online-Gaming'),
    ('E-Mail'), ('SMS / Anrufe'), ('andere')
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------------
-- Kategorien (Arten digitaler Gewalt)
-- ---------------------------------------------------------------------------
INSERT INTO category (name) VALUES
    ('Cyberstalking'), ('Cybermobbing'), ('Doxxing'), ('Bildbasierte Gewalt'),
    ('Hassrede & Drohungen'), ('Identitätsdiebstahl'), ('Sextortion'), ('Überwachung & Spyware'),
    -- Sammelkategorie: hierunter erscheinen oeffentlich alle selbst eingetragenen,
    -- noch nicht freigegebenen Kategorien
    ('Sonstige')
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------------
-- Keywords pro Kategorie. Postgres reduziert sie auf Wortstaemme:
-- "verfolgen" trifft auch "Verfolgung" (beides -> verfolg).
-- Partizipien werden NICHT gekuerzt ("verfolgt" bleibt verfolgt). Die Vorschlaege
-- (app/services/categorize.py) vergleichen Einzelwoerter deshalb per Praefix in beide
-- Richtungen ab 5 Zeichen: "verfolgt" trifft dadurch auch "Verfolgung".
-- Beide Formen trotzdem eintragen bei Partizipien mit "ge-" ("gemobbt" und "mobben")
-- und bei kurzen Staemmen unter 5 Zeichen ("Hass" und "Hasskommentare").
-- Pruefen mit: SELECT to_tsvector('german', 'Wort');
-- Zuordnung ueber den Kategorie-Namen statt ueber feste IDs.
-- ---------------------------------------------------------------------------
INSERT INTO keyword (category_id, word)
SELECT c.id, k.word
FROM (VALUES
    ('Cyberstalking', 'verfolgt'), ('Cyberstalking', 'Standort'), ('Cyberstalking', 'beobachtet'),
    ('Cyberstalking', 'auflauern'), ('Cyberstalking', 'ständig Nachrichten'), ('Cyberstalking', 'Tracker'),
    ('Cyberstalking', 'AirTag'), ('Cyberstalking', 'Stalking'),
    ('Cyberstalking', 'verfolgen'), ('Cyberstalking', 'beobachten'), ('Cyberstalking', 'Stalker'),

    ('Cybermobbing', 'gemobbt'), ('Cybermobbing', 'Mobbing'), ('Cybermobbing', 'ausgelacht'),
    ('Cybermobbing', 'bloßgestellt'), ('Cybermobbing', 'Gerüchte'), ('Cybermobbing', 'beleidigt'),
    ('Cybermobbing', 'ausgeschlossen'), ('Cybermobbing', 'Gruppenchat'),
    ('Cybermobbing', 'mobben'), ('Cybermobbing', 'Beleidigung'), ('Cybermobbing', 'auslachen'),
    ('Cybermobbing', 'bloßstellen'), ('Cybermobbing', 'ausschließen'),

    ('Doxxing', 'Doxxing'), ('Doxxing', 'Adresse veröffentlicht'), ('Doxxing', 'Wohnort'),
    ('Doxxing', 'Telefonnummer veröffentlicht'), ('Doxxing', 'private Daten'), ('Doxxing', 'Klarname'),

    ('Bildbasierte Gewalt', 'Nacktbilder'), ('Bildbasierte Gewalt', 'Nacktfotos'),
    ('Bildbasierte Gewalt', 'intime Bilder'), ('Bildbasierte Gewalt', 'Fotos verbreitet'),
    ('Bildbasierte Gewalt', 'Deepfake'), ('Bildbasierte Gewalt', 'heimlich gefilmt'),
    ('Bildbasierte Gewalt', 'Upskirting'),

    ('Hassrede & Drohungen', 'Hass'), ('Hassrede & Drohungen', 'Hasskommentare'),
    ('Hassrede & Drohungen', 'bedroht'), ('Hassrede & Drohungen', 'Drohung'),
    ('Hassrede & Drohungen', 'Morddrohung'), ('Hassrede & Drohungen', 'Hetze'),
    ('Hassrede & Drohungen', 'Shitstorm'),
    ('Hassrede & Drohungen', 'Bedrohung'), ('Hassrede & Drohungen', 'drohen'),

    ('Identitätsdiebstahl', 'Fake-Profil'), ('Identitätsdiebstahl', 'gehackt'),
    ('Identitätsdiebstahl', 'Account übernommen'), ('Identitätsdiebstahl', 'in meinem Namen'),
    ('Identitätsdiebstahl', 'Identität'), ('Identitätsdiebstahl', 'Hacker'),

    ('Sextortion', 'erpresst'), ('Sextortion', 'Erpressung'), ('Sextortion', 'Sextortion'),
    ('Sextortion', 'Geld gefordert'), ('Sextortion', 'drohte zu veröffentlichen'),

    ('Überwachung & Spyware', 'Spyware'), ('Überwachung & Spyware', 'Stalkerware'),
    ('Überwachung & Spyware', 'Handy kontrolliert'), ('Überwachung & Spyware', 'Nachrichten gelesen'),
    ('Überwachung & Spyware', 'mitgelesen'), ('Überwachung & Spyware', 'Ortung'),
    ('Überwachung & Spyware', 'überwacht'),
    ('Überwachung & Spyware', 'Überwachung'), ('Überwachung & Spyware', 'mitlesen')
) AS k(category_name, word)
JOIN category c ON c.name = k.category_name
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------------
-- Hilfsangebote (Links vor dem Livegang bitte pruefen!)
-- ---------------------------------------------------------------------------
INSERT INTO help_offer (name, url, description) VALUES
    ('HateAid', 'https://hateaid.org',
     'Beratung und Prozesskostenfinanzierung bei digitaler Gewalt.'),
    ('Hilfetelefon Gewalt gegen Frauen', 'https://www.hilfetelefon.de',
     'Rund um die Uhr, kostenlos und anonym: 116 016.'),
    ('aktiv gegen digitale Gewalt (bff)', 'https://www.aktiv-gegen-digitale-gewalt.de',
     'Informationen und Beratungsstellen des Bundesverbands Frauenberatungsstellen und Frauennotrufe.'),
    ('JUUUPORT', 'https://www.juuuport.de',
     'Online-Beratung von jungen Menschen für junge Menschen bei Problemen im Netz.'),
    ('Nummer gegen Kummer', 'https://www.nummergegenkummer.de',
     'Kostenlose und anonyme Beratung für Kinder, Jugendliche und Eltern.'),
    ('WEISSER RING', 'https://weisser-ring.de',
     'Unterstützung für Opfer von Kriminalität und Gewalt.')
ON CONFLICT DO NOTHING;

-- Welches Hilfsangebot passt zu welcher Kategorie (Zuordnung ueber Namen)
INSERT INTO category_help_offer (category_id, help_offer_id)
SELECT c.id, h.id
FROM (VALUES
    ('Cyberstalking', 'aktiv gegen digitale Gewalt (bff)'),
    ('Cyberstalking', 'Hilfetelefon Gewalt gegen Frauen'),
    ('Cyberstalking', 'WEISSER RING'),
    ('Cybermobbing', 'JUUUPORT'),
    ('Cybermobbing', 'Nummer gegen Kummer'),
    ('Cybermobbing', 'HateAid'),
    ('Doxxing', 'HateAid'),
    ('Doxxing', 'aktiv gegen digitale Gewalt (bff)'),
    ('Bildbasierte Gewalt', 'HateAid'),
    ('Bildbasierte Gewalt', 'Hilfetelefon Gewalt gegen Frauen'),
    ('Hassrede & Drohungen', 'HateAid'),
    ('Hassrede & Drohungen', 'WEISSER RING'),
    ('Identitätsdiebstahl', 'HateAid'),
    ('Sextortion', 'JUUUPORT'),
    ('Sextortion', 'Hilfetelefon Gewalt gegen Frauen'),
    ('Sextortion', 'WEISSER RING'),
    ('Überwachung & Spyware', 'aktiv gegen digitale Gewalt (bff)'),
    ('Überwachung & Spyware', 'Hilfetelefon Gewalt gegen Frauen')
) AS m(category_name, help_offer_name)
JOIN category c   ON c.name = m.category_name
JOIN help_offer h ON h.name = m.help_offer_name
ON CONFLICT DO NOTHING;
