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
-- Kategorien (Arten digitaler Gewalt) mit Glossar-Erklaerung, zwei Ebenen.
-- Hauptkategorien: parent_id = NULL. Reihenfolge = Reihenfolge in Wolke und Grafiken.
-- ---------------------------------------------------------------------------
INSERT INTO category (name, description) VALUES
    ('Cybermobbing',
     'Wenn dich jemand online immer wieder beleidigt, bloßstellt, bedroht oder bewusst ausschließt, '
     'zum Beispiel in Gruppenchats oder Kommentaren.'),
    ('Hatespeech',
     'Hasserfüllte, abwertende oder hetzende Inhalte gegen dich, oft wegen Herkunft, Geschlecht, '
     'Religion, Sexualität oder anderer Merkmale.'),
    ('Cyberstalking',
     'Wenn dich jemand online verfolgt, dich ständig kontaktiert, belästigt oder heimlich ortet.'),
    ('Datenmissbrauch',
     'Wenn deine Daten oder deine Identität ohne dein Einverständnis veröffentlicht, gestohlen oder '
     'missbraucht werden.'),
    ('Bildmissbrauch',
     'Wenn Bilder oder Videos von dir ohne dein Einverständnis geteilt, verändert oder gefälscht werden.'),
    ('Sexualisierte Gewalt',
     'Wenn dich jemand online sexuell erpresst, manipuliert oder ausnutzt.'),
    -- Sammelkategorie ohne Unterkategorien: wird direkt gewaehlt. Hierunter haengen auch
    -- alle selbst eingetragenen Kategorien (oeffentlich als "Sonstige")
    ('Sonstige',
     'Alles, was in keine der anderen Kategorien passt. Hier erscheinen auch selbst eingetragene Kategorien.')
ON CONFLICT DO NOTHING;

-- Unterkategorien: parent_id = Hauptkategorie (Zuordnung ueber den Namen)
INSERT INTO category (name, parent_id, description)
SELECT v.name, p.id, v.description
FROM (VALUES
    ('Beleidigung', 'Cybermobbing',
     'Wenn du online beschimpft, lächerlich gemacht oder bloßgestellt wirst.'),
    ('Ausgrenzung', 'Cybermobbing',
     'Wenn du gezielt aus Gruppen, Chats oder Communitys ausgeschlossen wirst.'),
    ('Gewaltandrohung', 'Cybermobbing',
     'Wenn dir online Gewalt angedroht wird, bis hin zu Mord- oder Vergewaltigungsdrohungen.'),
    ('Shitstorm', 'Cybermobbing',
     'Wenn sehr viele Menschen in kurzer Zeit Hass und Beleidigungen gegen dich richten.'),
    ('Rassismus', 'Hatespeech',
     'Abwertung oder Hetze wegen deiner Herkunft, Hautfarbe oder Religion.'),
    ('Frauenhass', 'Hatespeech',
     'Abwertung, Hetze oder Drohungen, weil du eine Frau bist (Misogynie, Sexismus).'),
    ('Diskriminierung', 'Hatespeech',
     'Benachteiligung oder Abwertung wegen eines Merkmals, z. B. Sexualität, Behinderung oder Alter.'),
    ('Entmenschlichung', 'Hatespeech',
     'Wenn dir dein Wert als Mensch abgesprochen wird, z. B. durch Vergleiche mit Tieren oder Dingen.'),
    ('Ortung', 'Cyberstalking',
     'Wenn jemand heimlich deinen Standort verfolgt oder dein Handy überwacht, z. B. mit Spyware oder AirTags.'),
    ('Spam', 'Cyberstalking',
     'Wenn du mit Nachrichten, Anrufen oder Kontaktversuchen überflutet wirst, oft über immer neue Konten.'),
    ('Belästigung', 'Cyberstalking',
     'Wenn dich jemand gegen deinen Willen immer wieder anschreibt, verfolgt oder bedrängt.'),
    ('Doxxing', 'Datenmissbrauch',
     'Wenn private Daten wie Adresse, Telefonnummer oder Arbeitsort ohne dein Einverständnis veröffentlicht werden.'),
    ('Fake-Profil', 'Datenmissbrauch',
     'Wenn jemand ein gefälschtes Profil mit deinem Namen oder deinen Bildern anlegt.'),
    ('Phishing', 'Datenmissbrauch',
     'Wenn jemand dich mit gefälschten Links oder Nachrichten dazu bringt, Passwörter oder Daten preiszugeben.'),
    ('Identitätsmissbrauch', 'Datenmissbrauch',
     'Wenn sich jemand als dich ausgibt, z. B. in deinem Namen schreibt, bestellt oder Verträge abschließt.'),
    ('Bildbasierte Gewalt', 'Bildmissbrauch',
     'Wenn intime Bilder oder Videos von dir ohne dein Einverständnis gemacht oder geteilt werden. '
     'Auch ungewollt zugeschickte sexuelle Bilder, zum Beispiel Dickpics.'),
    ('Deepfakes', 'Bildmissbrauch',
     'Mit KI gefälschte Bilder oder Videos, die dich in Situationen zeigen, die nie passiert sind.'),
    ('Face-Swap', 'Bildmissbrauch',
     'Wenn dein Gesicht in andere Bilder oder Videos montiert wird, z. B. in pornografisches Material.'),
    ('Sextortion', 'Sexualisierte Gewalt',
     'Wenn dich jemand mit intimen Bildern oder Videos erpresst, z. B. um Geld oder weitere Bilder zu bekommen.'),
    ('Romance Scam', 'Sexualisierte Gewalt',
     'Wenn dir jemand online Liebe vortäuscht, um dich emotional abhängig zu machen und auszunutzen.'),
    ('Cybergrooming', 'Sexualisierte Gewalt',
     'Wenn Erwachsene online gezielt Kontakt zu Kindern oder Jugendlichen aufnehmen, Vertrauen aufbauen '
     'und sie sexuell manipulieren oder missbrauchen wollen.')
) AS v(name, parent, description)
JOIN category p ON p.name = v.parent AND p.parent_id IS NULL
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------------
-- Keywords pro Unterkategorie (bzw. "Sonstige"). Postgres reduziert sie auf Wortstaemme:
-- "verfolgen" trifft auch "Verfolgung" (beides -> verfolg).
-- Partizipien werden NICHT gekuerzt ("verfolgt" bleibt verfolgt). Die Vorschlaege
-- (app/services/categorize.py) vergleichen Einzelwoerter deshalb per Praefix in beide
-- Richtungen ab 5 Zeichen: "verfolgt" trifft dadurch auch "Verfolgung".
-- Beide Formen trotzdem eintragen bei Partizipien mit "ge-" ("gemobbt" und "mobben")
-- und bei kurzen Staemmen unter 5 Zeichen ("Hass" und "Hasskommentare").
-- Phrasen mit Fuellwoertern ("in meinem Namen") muessen wortgenau im Text stehen.
-- Vorsicht bei Woertern, deren Stamm einem haeufigen Wort gleicht ("Würde" -> wurd wie "wurde"):
-- dann als Phrase eintragen ("meine Würde").
-- Pruefen mit: SELECT to_tsvector('german', 'Wort');
-- Zuordnung ueber den Kategorie-Namen statt ueber feste IDs.
-- ---------------------------------------------------------------------------
INSERT INTO keyword (category_id, word)
SELECT c.id, k.word
FROM (VALUES
    ('Beleidigung', 'beleidigt'), ('Beleidigung', 'Beleidigung'), ('Beleidigung', 'beleidigende'),
    ('Beleidigung', 'beschimpft'), ('Beleidigung', 'Beschimpfung'),
    ('Beleidigung', 'gemobbt'), ('Beleidigung', 'mobben'), ('Beleidigung', 'Mobbing'),
    ('Beleidigung', 'ausgelacht'), ('Beleidigung', 'auslachen'),
    ('Beleidigung', 'bloßgestellt'), ('Beleidigung', 'bloßstellen'),
    ('Beleidigung', 'gedemütigt'), ('Beleidigung', 'Gerüchte'), ('Beleidigung', 'Memes'),
    ('Beleidigung', 'lächerlich'),

    ('Ausgrenzung', 'ausgeschlossen'), ('Ausgrenzung', 'ausschließen'), ('Ausgrenzung', 'Ausgrenzung'),
    ('Ausgrenzung', 'ausgegrenzt'), ('Ausgrenzung', 'isoliert'), ('Ausgrenzung', 'Gruppenchat'),
    ('Ausgrenzung', 'niemand mehr mit mir'),

    ('Gewaltandrohung', 'bedroht'), ('Gewaltandrohung', 'Bedrohung'),
    ('Gewaltandrohung', 'drohen'), ('Gewaltandrohung', 'droht'), ('Gewaltandrohung', 'Drohung'),
    ('Gewaltandrohung', 'Drohnachrichten'), ('Gewaltandrohung', 'Drohanrufe'),
    ('Gewaltandrohung', 'Gewaltandrohung'), ('Gewaltandrohung', 'Morddrohung'),
    ('Gewaltandrohung', 'Vergewaltigungsdrohung'), ('Gewaltandrohung', 'Todesangst'),
    ('Gewaltandrohung', 'Gewalt anzutun'), ('Gewaltandrohung', 'Prügel'),

    ('Shitstorm', 'Shitstorm'), ('Shitstorm', 'Hass'), ('Shitstorm', 'Hasswelle'),
    ('Shitstorm', 'Hasskommentare'), ('Shitstorm', 'Hassnachrichten'),
    ('Shitstorm', 'Hetze'), ('Shitstorm', 'Hetzkampagne'),

    ('Rassismus', 'rassistisch'), ('Rassismus', 'Rassismus'), ('Rassismus', 'Herkunft'),
    ('Rassismus', 'Hautfarbe'),

    ('Frauenhass', 'Frauenhass'), ('Frauenhass', 'frauenfeindlich'), ('Frauenhass', 'misogyn'),
    ('Frauenhass', 'sexistisch'), ('Frauenhass', 'Sexismus'),

    ('Diskriminierung', 'diskriminiert'), ('Diskriminierung', 'Diskriminierung'),
    ('Diskriminierung', 'diskriminierende'), ('Diskriminierung', 'Vorurteile'),
    ('Diskriminierung', 'Hatespeech'), ('Diskriminierung', 'queerfeindlich'),
    ('Diskriminierung', 'homophob'), ('Diskriminierung', 'transfeindlich'),

    ('Entmenschlichung', 'entmenschlicht'), ('Entmenschlichung', 'entmenschlichend'),
    ('Entmenschlichung', 'Entmenschlichung'), ('Entmenschlichung', 'Existenzrecht'),
    ('Entmenschlichung', 'meine Würde'), ('Entmenschlichung', 'Menschenwürde'),

    ('Ortung', 'Standort'), ('Ortung', 'Ortung'), ('Ortung', 'geortet'), ('Ortung', 'AirTag'),
    ('Ortung', 'Tracker'), ('Ortung', 'Spyware'), ('Ortung', 'Stalkerware'), ('Ortung', 'Spy-App'),
    ('Ortung', 'überwacht'), ('Ortung', 'Überwachung'), ('Ortung', 'überwachen'),
    ('Ortung', 'Bewegungsprofil'), ('Ortung', 'Handy kontrolliert'), ('Ortung', 'kontrollierte'),
    ('Ortung', 'mitgelesen'), ('Ortung', 'mitlesen'), ('Ortung', 'Nachrichten gelesen'),

    ('Spam', 'Spam'), ('Spam', 'zugespamt'), ('Spam', 'ständig Nachrichten'),
    ('Spam', 'hunderte Nachrichten'), ('Spam', 'Kontaktversuche'), ('Spam', 'neue Konten'),

    ('Belästigung', 'belästigt'), ('Belästigung', 'Belästigung'), ('Belästigung', 'belästigen'),
    ('Belästigung', 'verfolgt'), ('Belästigung', 'verfolgen'),
    ('Belästigung', 'Stalking'), ('Belästigung', 'Stalker'),
    ('Belästigung', 'beobachtet'), ('Belästigung', 'beobachten'), ('Belästigung', 'auflauern'),
    ('Belästigung', 'kein Nein'),

    ('Doxxing', 'Doxxing'), ('Doxxing', 'Adresse veröffentlicht'), ('Doxxing', 'Wohnadresse'),
    ('Doxxing', 'Wohnort'), ('Doxxing', 'Telefonnummer veröffentlicht'), ('Doxxing', 'Handynummer'),
    ('Doxxing', 'private Daten'), ('Doxxing', 'Klarname'), ('Doxxing', 'Kontaktdaten'),
    ('Doxxing', 'geleakt'), ('Doxxing', 'private Informationen'), ('Doxxing', 'Arbeitsort'),
    ('Doxxing', 'Arbeitsstelle'),

    ('Fake-Profil', 'Fake-Profil'), ('Fake-Profil', 'Fake-Account'),
    ('Fake-Profil', 'gefälschtes Profil'), ('Fake-Profil', 'gefälschte Profile'),
    ('Fake-Profil', 'gefälschte Accounts'),

    ('Phishing', 'Phishing'), ('Phishing', 'Zugangsdaten'), ('Phishing', 'Passwörter'),
    ('Phishing', 'Passwort'), ('Phishing', 'gehackt'), ('Phishing', 'Hacker'),
    ('Phishing', 'Account übernommen'), ('Phishing', 'gefälschter Link'),

    ('Identitätsmissbrauch', 'Identität'), ('Identitätsmissbrauch', 'Identitätsdiebstahl'),
    ('Identitätsmissbrauch', 'Identitätsmissbrauch'), ('Identitätsmissbrauch', 'in meinem Namen'),
    ('Identitätsmissbrauch', 'als meine Person'), ('Identitätsmissbrauch', 'als mich ausgegeben'),

    ('Bildbasierte Gewalt', 'Nacktbilder'), ('Bildbasierte Gewalt', 'Nacktfotos'),
    ('Bildbasierte Gewalt', 'Nudes'), ('Bildbasierte Gewalt', 'intime Bilder'),
    ('Bildbasierte Gewalt', 'intime Fotos'), ('Bildbasierte Gewalt', 'intimen Bilder'),
    ('Bildbasierte Gewalt', 'intimste Aufnahmen'), ('Bildbasierte Gewalt', 'intimer'),
    ('Bildbasierte Gewalt', 'Fotos verbreitet'), ('Bildbasierte Gewalt', 'heimlich gefilmt'),
    ('Bildbasierte Gewalt', 'Upskirting'), ('Bildbasierte Gewalt', 'Dickpic'),
    ('Bildbasierte Gewalt', 'Penisbilder'), ('Bildbasierte Gewalt', 'sexuelle Nachrichten'),
    ('Bildbasierte Gewalt', 'Bildbasierte Gewalt'),

    ('Deepfakes', 'Deepfake'), ('Deepfakes', 'Deepfakes'), ('Deepfakes', 'KI'),
    ('Deepfakes', 'gefälschte Nacktbilder'), ('Deepfakes', 'gefälschte Videos'),

    ('Face-Swap', 'Face-Swap'), ('Face-Swap', 'hineineditiert'), ('Face-Swap', 'montiert'),
    ('Face-Swap', 'mein Gesicht'), ('Face-Swap', 'anzügliche'),

    ('Sextortion', 'erpresst'), ('Sextortion', 'erpressen'), ('Sextortion', 'Erpressung'),
    ('Sextortion', 'erpresserische'), ('Sextortion', 'Sextortion'), ('Sextortion', 'Geld gefordert'),
    ('Sextortion', 'drohte zu veröffentlichen'), ('Sextortion', 'Androhung der Veröffentlichung'),
    ('Sextortion', 'Webcam'),

    ('Romance Scam', 'Romance Scam'), ('Romance Scam', 'Romance Scammer'),
    ('Romance Scam', 'Liebesbetrug'), ('Romance Scam', 'Liebe vorgetäuscht'),
    ('Romance Scam', 'Liebe vor'), ('Romance Scam', 'Gefühlsnetz'),
    ('Romance Scam', 'emotional abhängig'), ('Romance Scam', 'Geld zu verlangen'),

    ('Cybergrooming', 'Grooming'), ('Cybergrooming', 'Cybergrooming'), ('Cybergrooming', 'Groomer'),
    ('Cybergrooming', 'älterer Mann'), ('Cybergrooming', 'viel älter'), ('Cybergrooming', 'minderjährig'),
    ('Cybergrooming', 'Geheimnis'), ('Cybergrooming', 'treffen wollte'), ('Cybergrooming', 'Komplimente'),
    ('Cybergrooming', 'gezielt Kontakt'), ('Cybergrooming', 'gezielt angeschrieben'),
    ('Cybergrooming', 'Gleichaltrige'), ('Cybergrooming', 'ältere Person'),
    -- "Vertrauen" allein wuerde per Praefix auch "Vertrauenslehrerin" treffen, deshalb als Phrase
    ('Cybergrooming', 'mein Vertrauen'), ('Cybergrooming', 'falschen Vorwänden'),
    ('Cybergrooming', 'sexuell auszubeuten')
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

-- Welches Hilfsangebot passt zu welcher Hauptkategorie (Zuordnung ueber Namen).
-- Unterkategorien bekommen die Angebote ihrer Hauptkategorie (siehe app/routers/options.py).
-- "Sonstige" bekommt bewusst keins: dann zeigt das Backend alle Angebote.
INSERT INTO category_help_offer (category_id, help_offer_id)
SELECT c.id, h.id
FROM (VALUES
    ('Cybermobbing', 'JUUUPORT'),
    ('Cybermobbing', 'Nummer gegen Kummer'),
    ('Cybermobbing', 'HateAid'),
    ('Hatespeech', 'HateAid'),
    ('Hatespeech', 'Internet-Beschwerdestelle'),
    ('Hatespeech', 'WEISSER RING'),
    ('Cyberstalking', 'aktiv gegen digitale Gewalt (bff)'),
    ('Cyberstalking', 'Hilfetelefon Gewalt gegen Frauen'),
    ('Cyberstalking', 'WEISSER RING'),
    ('Datenmissbrauch', 'HateAid'),
    ('Datenmissbrauch', 'Internet-Beschwerdestelle'),
    ('Datenmissbrauch', 'aktiv gegen digitale Gewalt (bff)'),
    ('Bildmissbrauch', 'StopNCII'),
    ('Bildmissbrauch', 'HateAid'),
    ('Bildmissbrauch', 'Hilfetelefon Gewalt gegen Frauen'),
    ('Sexualisierte Gewalt', 'StopNCII'),
    ('Sexualisierte Gewalt', 'jugendschutz.net'),
    ('Sexualisierte Gewalt', 'Nummer gegen Kummer'),
    ('Sexualisierte Gewalt', 'Hilfetelefon Gewalt gegen Frauen')
) AS m(category_name, help_offer_name)
JOIN category c   ON c.name = m.category_name AND c.parent_id IS NULL
JOIN help_offer h ON h.name = m.help_offer_name
ON CONFLICT DO NOTHING;
