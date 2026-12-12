-- Startdaten fuer "du bist nicht allein". Antworten wie im Formular (Stand Dezember 2026).
-- Mehrfach ausfuehrbar: ON CONFLICT DO NOTHING ueberspringt vorhandene Eintraege.
-- ACHTUNG: Glossartexte, Keywords und Hilfsangebote muessen vom Team geprueft werden.

-- ---------------------------------------------------------------------------
-- Antworten der Fragen (Reihenfolge = Reihenfolge im Formular bzw. in den Grafiken)
-- ---------------------------------------------------------------------------
INSERT INTO gender (name) VALUES
    ('divers'), ('nicht-binär'), ('weiblich'), ('männlich'), ('andere')
ON CONFLICT DO NOTHING;

-- ohne Ueberschneidungen (im Formular standen 18-30, 30-40, 40-50)
INSERT INTO age_group (name) VALUES
    ('Unter 14'), ('14-17'), ('18-29'), ('30-39'), ('40-49'), ('Ab 50')
ON CONFLICT DO NOTHING;

INSERT INTO perpetrator_relation (name) VALUES
    ('Die Person ist mein*e (Ex-)Partner*in'),
    ('Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    ('Ich kenne die Person/en gut aus dem digitalen Raum.'),
    ('Die Person/en ist/sind für mich fremd.')
ON CONFLICT DO NOTHING;

-- nur gefragt, wenn die Erfahrung in der Vergangenheit liegt
INSERT INTO time_since (name) VALUES
    ('<1 Woche'), ('<1 Monat'), ('<6 Monate'), ('<1 Jahr'), ('<2 Jahre'), ('>2 Jahre')
ON CONFLICT DO NOTHING;

INSERT INTO frequency (name) VALUES
    ('täglich'), ('mehrmals pro Woche'), ('etwa 1x/Woche'), ('mehrmals pro Monat'),
    ('seltener'), ('einmaliges Erlebnis')
ON CONFLICT DO NOTHING;

-- Hilfe-Tabelle: Zeilen (Stellen) und Spalten (Bewertungen)
INSERT INTO help_source (name) VALUES
    ('Familie'), ('Freund*innen'),
    ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen'),
    ('Hilfsorganisation'), ('Jugendamt'), ('Polizei'), ('Andere')
ON CONFLICT DO NOTHING;

INSERT INTO help_rating (name) VALUES
    ('nicht in Anspruch genommen'), ('hat geholfen'), ('hat nicht geholfen'),
    ('hat es noch schlimmer gemacht')
ON CONFLICT DO NOTHING;

-- max. 3 pro Geschichte
INSERT INTO platform (name) VALUES
    ('TikTok'), ('Instagram'), ('Snapchat'), ('WhatsApp'), ('Facebook'), ('YouTube'),
    ('Reddit'), ('LinkedIn'), ('X (ehem. Twitter)'), ('Discord'),
    ('Pornographische Websites'), ('Only Fans'), ('Online Spiele')
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------------
-- Kategorien (Arten digitaler Gewalt) mit Glossar-Erklaerung
-- ---------------------------------------------------------------------------
INSERT INTO category (name, description) VALUES
    ('Cybermobbing',
     'Wenn dich jemand online immer wieder beleidigt, bloßstellt, Gerüchte über dich verbreitet '
     'oder dich bewusst ausschließt, zum Beispiel in Gruppenchats.'),
    ('Hassrede & Bedrohung',
     'Hasserfüllte, abwertende oder hetzende Inhalte gegen dich, oft wegen Herkunft, Geschlecht, '
     'Religion, Sexualität oder Meinung, bis hin zu Gewalt- oder Morddrohungen.'),
    ('Cyberstalking & Überwachung',
     'Wenn dich jemand online verfolgt, dir ständig schreibt oder mit immer neuen Konten auftaucht. '
     'Auch, wenn jemand dein Handy kontrolliert, deine Nachrichten mitliest oder dich heimlich ortet, '
     'zum Beispiel mit Spyware oder AirTags.'),
    ('Bildbasierte sexualisierte Gewalt',
     'Wenn intime Bilder oder Videos von dir ohne dein Einverständnis gemacht, geteilt oder gefälscht '
     'werden (Deepfakes). Auch ungewollt zugeschickte sexuelle Bilder oder Nachrichten, zum Beispiel Dickpics.'),
    ('Sextortion',
     'Wenn dich jemand mit intimen Bildern oder Videos erpresst, zum Beispiel um Geld oder weitere '
     'Bilder zu bekommen.'),
    ('Cybergrooming',
     'Wenn Erwachsene online gezielt Kontakt zu Kindern oder Jugendlichen aufnehmen, Vertrauen aufbauen '
     'und sie sexuell manipulieren oder missbrauchen wollen.'),
    ('Doxxing & Identitätsmissbrauch',
     'Wenn private Daten wie Adresse, Telefonnummer oder dein echter Name ohne dein Einverständnis '
     'veröffentlicht werden. Auch, wenn sich jemand als dich ausgibt, zum Beispiel mit einem Fake-Profil '
     'oder über dein gehacktes Konto.'),
    -- Sammelkategorie: hierunter erscheinen oeffentlich alle selbst eingetragenen,
    -- noch nicht freigegebenen Kategorien
    ('Sonstige',
     'Alles, was in keine der anderen Kategorien passt. Hier erscheinen auch selbst eingetragene Kategorien.')
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------------
-- Keywords pro Kategorie. Postgres reduziert sie auf Wortstaemme:
-- "verfolgen" trifft auch "Verfolgung" (beides -> verfolg).
-- Partizipien werden NICHT gekuerzt ("verfolgt" bleibt verfolgt). Die Vorschlaege
-- (app/services/categorize.py) vergleichen Einzelwoerter deshalb per Praefix in beide
-- Richtungen ab 5 Zeichen: "verfolgt" trifft dadurch auch "Verfolgung".
-- Beide Formen trotzdem eintragen bei Partizipien mit "ge-" ("gemobbt" und "mobben")
-- und bei kurzen Staemmen unter 5 Zeichen ("Hass" und "Hasskommentare").
-- Phrasen mit Fuellwoertern ("in meinem Namen") muessen wortgenau im Text stehen.
-- Pruefen mit: SELECT to_tsvector('german', 'Wort');
-- Zuordnung ueber den Kategorie-Namen statt ueber feste IDs.
-- ---------------------------------------------------------------------------
INSERT INTO keyword (category_id, word)
SELECT c.id, k.word
FROM (VALUES
    ('Cybermobbing', 'gemobbt'), ('Cybermobbing', 'mobben'), ('Cybermobbing', 'Mobbing'),
    ('Cybermobbing', 'ausgelacht'), ('Cybermobbing', 'auslachen'),
    ('Cybermobbing', 'bloßgestellt'), ('Cybermobbing', 'bloßstellen'),
    ('Cybermobbing', 'Gerüchte'), ('Cybermobbing', 'beleidigt'), ('Cybermobbing', 'Beleidigung'),
    ('Cybermobbing', 'beleidigende'), ('Cybermobbing', 'ausgeschlossen'), ('Cybermobbing', 'ausschließen'),
    ('Cybermobbing', 'Gruppenchat'), ('Cybermobbing', 'Memes'), ('Cybermobbing', 'lächerlich'),

    ('Hassrede & Bedrohung', 'Hass'), ('Hassrede & Bedrohung', 'Hasskommentare'),
    ('Hassrede & Bedrohung', 'Hassnachrichten'), ('Hassrede & Bedrohung', 'Hatespeech'),
    ('Hassrede & Bedrohung', 'Hetze'), ('Hassrede & Bedrohung', 'Shitstorm'),
    ('Hassrede & Bedrohung', 'bedroht'), ('Hassrede & Bedrohung', 'Bedrohung'),
    ('Hassrede & Bedrohung', 'drohen'), ('Hassrede & Bedrohung', 'droht'), ('Hassrede & Bedrohung', 'Drohung'),
    ('Hassrede & Bedrohung', 'Drohnachrichten'),
    ('Hassrede & Bedrohung', 'Morddrohung'), ('Hassrede & Bedrohung', 'Vergewaltigungsdrohung'),
    ('Hassrede & Bedrohung', 'rassistisch'), ('Hassrede & Bedrohung', 'beschimpft'),
    ('Hassrede & Bedrohung', 'Beschimpfung'),

    ('Cyberstalking & Überwachung', 'verfolgt'), ('Cyberstalking & Überwachung', 'verfolgen'),
    ('Cyberstalking & Überwachung', 'Stalking'), ('Cyberstalking & Überwachung', 'Stalker'),
    ('Cyberstalking & Überwachung', 'beobachtet'), ('Cyberstalking & Überwachung', 'beobachten'),
    ('Cyberstalking & Überwachung', 'Standort'), ('Cyberstalking & Überwachung', 'auflauern'),
    ('Cyberstalking & Überwachung', 'ständig Nachrichten'), ('Cyberstalking & Überwachung', 'Tracker'),
    ('Cyberstalking & Überwachung', 'AirTag'), ('Cyberstalking & Überwachung', 'Ortung'),
    ('Cyberstalking & Überwachung', 'Spyware'), ('Cyberstalking & Überwachung', 'Stalkerware'),
    ('Cyberstalking & Überwachung', 'überwacht'), ('Cyberstalking & Überwachung', 'Überwachung'),
    ('Cyberstalking & Überwachung', 'Handy kontrolliert'), ('Cyberstalking & Überwachung', 'kontrollierte'),
    ('Cyberstalking & Überwachung', 'mitgelesen'), ('Cyberstalking & Überwachung', 'mitlesen'),
    ('Cyberstalking & Überwachung', 'Nachrichten gelesen'),

    ('Bildbasierte sexualisierte Gewalt', 'Nacktbilder'), ('Bildbasierte sexualisierte Gewalt', 'Nacktfotos'),
    ('Bildbasierte sexualisierte Gewalt', 'Nudes'), ('Bildbasierte sexualisierte Gewalt', 'intime Bilder'),
    ('Bildbasierte sexualisierte Gewalt', 'intime Fotos'), ('Bildbasierte sexualisierte Gewalt', 'intimer'),
    ('Bildbasierte sexualisierte Gewalt', 'Fotos verbreitet'), ('Bildbasierte sexualisierte Gewalt', 'heimlich gefilmt'),
    ('Bildbasierte sexualisierte Gewalt', 'Upskirting'), ('Bildbasierte sexualisierte Gewalt', 'Deepfake'),
    ('Bildbasierte sexualisierte Gewalt', 'Dickpic'), ('Bildbasierte sexualisierte Gewalt', 'Penisbilder'),
    ('Bildbasierte sexualisierte Gewalt', 'sexuelle Nachrichten'), ('Bildbasierte sexualisierte Gewalt', 'anzügliche'),

    ('Sextortion', 'erpresst'), ('Sextortion', 'erpressen'), ('Sextortion', 'Erpressung'),
    ('Sextortion', 'Sextortion'), ('Sextortion', 'Geld gefordert'),
    ('Sextortion', 'drohte zu veröffentlichen'), ('Sextortion', 'Webcam'),

    ('Cybergrooming', 'Grooming'), ('Cybergrooming', 'Cybergrooming'), ('Cybergrooming', 'Groomer'),
    ('Cybergrooming', 'älterer Mann'), ('Cybergrooming', 'viel älter'), ('Cybergrooming', 'minderjährig'),
    ('Cybergrooming', 'Geheimnis'), ('Cybergrooming', 'treffen wollte'), ('Cybergrooming', 'Komplimente'),
    ('Cybergrooming', 'gezielt Kontakt'), ('Cybergrooming', 'Gleichaltrige'), ('Cybergrooming', 'ältere Person'),
    -- "Vertrauen" allein wuerde per Praefix auch "Vertrauenslehrerin" treffen, deshalb als Phrase
    ('Cybergrooming', 'mein Vertrauen'), ('Cybergrooming', 'emotional abhängig'),
    ('Cybergrooming', 'falschen Vorwänden'),

    ('Doxxing & Identitätsmissbrauch', 'Doxxing'), ('Doxxing & Identitätsmissbrauch', 'Adresse veröffentlicht'),
    ('Doxxing & Identitätsmissbrauch', 'Wohnort'), ('Doxxing & Identitätsmissbrauch', 'Telefonnummer veröffentlicht'),
    ('Doxxing & Identitätsmissbrauch', 'Handynummer'), ('Doxxing & Identitätsmissbrauch', 'private Daten'),
    ('Doxxing & Identitätsmissbrauch', 'Klarname'), ('Doxxing & Identitätsmissbrauch', 'Fake-Profil'),
    ('Doxxing & Identitätsmissbrauch', 'gehackt'), ('Doxxing & Identitätsmissbrauch', 'Account übernommen'),
    ('Doxxing & Identitätsmissbrauch', 'in meinem Namen'), ('Doxxing & Identitätsmissbrauch', 'Identität'),
    ('Doxxing & Identitätsmissbrauch', 'Identitätsdiebstahl'), ('Doxxing & Identitätsmissbrauch', 'Hacker'),
    ('Doxxing & Identitätsmissbrauch', 'Kontaktdaten'), ('Doxxing & Identitätsmissbrauch', 'geleakt'),
    ('Doxxing & Identitätsmissbrauch', 'private Informationen'), ('Doxxing & Identitätsmissbrauch', 'Arbeitsort'),
    ('Doxxing & Identitätsmissbrauch', 'gefälschte Profile'), ('Doxxing & Identitätsmissbrauch', 'gefälschte Accounts'),
    ('Doxxing & Identitätsmissbrauch', 'Zugangsdaten')
) AS k(category_name, word)
JOIN category c ON c.name = k.category_name
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------------
-- Hilfsangebote (Links vor dem Livegang bitte pruefen!)
-- ---------------------------------------------------------------------------
INSERT INTO help_offer (name, url, description) VALUES
    ('HateAid', 'https://hateaid.org/betroffenenberatung/',
     'Beratung und Prozesskostenfinanzierung bei digitaler Gewalt.'),
    ('Hilfetelefon Gewalt gegen Frauen', 'https://www.hilfetelefon.de',
     'Rund um die Uhr, kostenlos und anonym: 116 016.'),
    ('aktiv gegen digitale Gewalt (bff)', 'https://www.aktiv-gegen-digitale-gewalt.de',
     'Informationen und Beratungsstellen des Bundesverbands Frauenberatungsstellen und Frauennotrufe.'),
    ('JUUUPORT', 'https://www.juuuport.de/beratung',
     'Online-Beratung von jungen Menschen für junge Menschen bei Problemen im Netz.'),
    ('Nummer gegen Kummer', 'https://www.nummergegenkummer.de',
     'Kostenlose und anonyme Beratung für Kinder, Jugendliche und Eltern: 116 111.'),
    ('WEISSER RING', 'https://weisser-ring.de',
     'Unterstützung für Opfer von Kriminalität und Gewalt: 116 006.'),
    ('StopNCII', 'https://stopncii.org/',
     'Hilft dabei, intime Bilder, die ohne Einverständnis geteilt werden, von Plattformen entfernen zu lassen.'),
    ('jugendschutz.net', 'https://www.jugendschutz.net/',
     'Kompetenzzentrum für den Jugendschutz im Internet; nimmt Hinweise auf gefährdende Inhalte entgegen.'),
    ('Internet-Beschwerdestelle', 'https://www.internet-beschwerdestelle.de/',
     'Hier kannst du rechtswidrige Inhalte im Netz melden.')
ON CONFLICT DO NOTHING;

-- Welches Hilfsangebot passt zu welcher Kategorie (Zuordnung ueber Namen).
-- "Sonstige" bekommt bewusst keins: dann zeigt das Backend alle Angebote.
INSERT INTO category_help_offer (category_id, help_offer_id)
SELECT c.id, h.id
FROM (VALUES
    ('Cybermobbing', 'JUUUPORT'),
    ('Cybermobbing', 'Nummer gegen Kummer'),
    ('Cybermobbing', 'HateAid'),
    ('Hassrede & Bedrohung', 'HateAid'),
    ('Hassrede & Bedrohung', 'Internet-Beschwerdestelle'),
    ('Hassrede & Bedrohung', 'WEISSER RING'),
    ('Cyberstalking & Überwachung', 'aktiv gegen digitale Gewalt (bff)'),
    ('Cyberstalking & Überwachung', 'Hilfetelefon Gewalt gegen Frauen'),
    ('Cyberstalking & Überwachung', 'WEISSER RING'),
    ('Bildbasierte sexualisierte Gewalt', 'StopNCII'),
    ('Bildbasierte sexualisierte Gewalt', 'HateAid'),
    ('Bildbasierte sexualisierte Gewalt', 'Hilfetelefon Gewalt gegen Frauen'),
    ('Sextortion', 'StopNCII'),
    ('Sextortion', 'JUUUPORT'),
    ('Sextortion', 'Hilfetelefon Gewalt gegen Frauen'),
    ('Cybergrooming', 'jugendschutz.net'),
    ('Cybergrooming', 'Nummer gegen Kummer'),
    ('Cybergrooming', 'JUUUPORT'),
    ('Doxxing & Identitätsmissbrauch', 'HateAid'),
    ('Doxxing & Identitätsmissbrauch', 'Internet-Beschwerdestelle'),
    ('Doxxing & Identitätsmissbrauch', 'aktiv gegen digitale Gewalt (bff)')
) AS m(category_name, help_offer_name)
JOIN category c   ON c.name = m.category_name
JOIN help_offer h ON h.name = m.help_offer_name
ON CONFLICT DO NOTHING;
