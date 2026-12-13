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
     'Beim Cybermobbing werden Menschen meist über einen längeren Zeitraum absichtlich und '
     'wiederholt über digitale Medien beleidigt, bedroht, bloßgestellt oder ausgegrenzt. Das kann '
     'z.B. in Chatgruppen, Online-Foren oder sozialen Netzwerken passieren. Oft beteiligen sich '
     'viele Personen gleichzeitig, bis hin zu einem Shitstorm.'),
    ('Hatespeech',
     'Hatespeech (Hassrede im Netz) meint beleidigende, abwertende, bedrohende oder aufhetzende '
     'Äußerungen in digitalen Medien. Sie richtet sich gegen Einzelpersonen oder ganze Gruppen, '
     'z.B. aufgrund von Herkunft, Geschlecht, sexueller Orientierung, geschlechtlicher Identität, '
     'Religion, Alter oder Behinderung. Hatespeech reicht von Diskriminierung und Rassismus über '
     'Frauenhass bis zur Entmenschlichung ganzer Gruppen.'),
    ('Cyberstalking',
     'Cyberstalking bezeichnet das hartnäckige Nachstellen, Belästigen, Überwachen und '
     'Kontaktieren einer Person über digitale Medien und Technologien, z.B. durch Ortung, '
     'massenhafte Nachrichten oder ständiges Kontaktieren. Den Täter*innen geht es oft um '
     'Kontrolle, Macht und Einschüchterung. Häufig kommen sie aus dem persönlichen Umfeld der '
     'Betroffenen, z.B. Ex-Partner*innen.'),
    ('Datenmissbrauch',
     'Datenmissbrauch bezeichnet das unerlaubte Sammeln, Verwenden oder Veröffentlichen '
     'persönlicher Daten einer Person. Täter*innen nutzen die Daten, um Betroffene bloßzustellen, '
     'zu täuschen, finanziell zu schädigen oder in ihrem Namen zu handeln, z.B. durch Doxxing, '
     'Fake-Profile, Phishing oder Identitätsmissbrauch.'),
    ('Bildmissbrauch',
     'Beim Bildmissbrauch werden Fotos oder Videos einer Person ohne ihre Zustimmung aufgenommen, '
     'verbreitet oder manipuliert. Das kann private oder intime Aufnahmen betreffen, aber auch '
     'öffentlich gepostete Bilder, die aus dem Zusammenhang gerissen oder mit KI verfälscht '
     'werden, z.B. durch Deep Fakes oder Face-Swaps.'),
    ('Sexualisierte Gewalt',
     'Sexualisierte Gewalt im Netz umfasst verschiedene Formen von sexueller Belästigung, '
     'Nötigung, Erpressung oder Ausbeutung mithilfe digitaler Technologien. Dazu zählen z.B. die '
     'Erpressung mit intimen Aufnahmen (Sextortion), vorgetäuschte Liebesbeziehungen, die zum '
     'Erschleichen von Geld oder Bildern dienen (Romance Scam), und die gezielte Kontaktaufnahme '
     'Erwachsener zu Minderjährigen, um sie sexuell zu missbrauchen (Cybergrooming).'),
    -- Sammelkategorie ohne Unterkategorien: wird direkt gewaehlt. Hierunter haengen auch
    -- alle selbst eingetragenen Kategorien (oeffentlich als "Sonstige")
    ('Sonstige',
     'Unter "Sonstige" fallen Erfahrungen mit digitaler Gewalt, die keiner der anderen Kategorien '
     'eindeutig zugeordnet werden können oder mehrere Formen miteinander verbinden.')
ON CONFLICT DO NOTHING;

-- Unterkategorien: parent_id = Hauptkategorie (Zuordnung ueber den Namen)
INSERT INTO category (name, parent_id, description)
SELECT v.name, p.id, v.description
FROM (VALUES
    ('Beleidigung', 'Cybermobbing',
     'Beleidigungen sind abwertende, herabwürdigende oder ehrverletzende Äußerungen über eine '
     'Person, z.B. in Kommentaren, Direktnachrichten oder Posts. Im Netz erreichen sie oft ein '
     'großes Publikum und bleiben dauerhaft sichtbar, weil Screenshots und Weiterleitungen sie '
     'schnell verbreiten. Beleidigungen können strafbar sein und angezeigt werden.'),
    ('Ausgrenzung', 'Cybermobbing',
     'Bei der digitalen Ausgrenzung wird eine Person gezielt aus Online-Gruppen oder '
     '-Gemeinschaften ausgeschlossen, z.B. aus Klassen- oder Arbeitschats, Messenger-Gruppen oder '
     'Online-Spielen. Dazu gehört auch, sie bewusst zu ignorieren oder Gerüchte über sie zu '
     'streuen, damit sich andere von ihr abwenden.'),
    ('Gewaltandrohung', 'Cybermobbing',
     'Bei einer Gewaltandrohung wird einer Person oder ihr nahestehenden Menschen körperliche oder '
     'andere Gewalt angekündigt, z.B. per Nachricht, Kommentar oder E-Mail. Auch wenn die Drohung '
     'nicht umgesetzt wird, kann sie Betroffene stark verängstigen und einschüchtern. Drohungen '
     'sollten gesichert (z.B. per Screenshot) und können angezeigt werden.'),
    ('Shitstorm', 'Cybermobbing',
     'Ein Shitstorm ist eine Welle massenhafter, oft aggressiver und beleidigender Kommentare und '
     'Nachrichten, die sich innerhalb kurzer Zeit gegen eine Person, Gruppe oder Organisation '
     'richtet. Auslöser ist häufig ein einzelner Post oder eine Aussage. Viele Beteiligte kennen '
     'den eigentlichen Anlass gar nicht, sondern schließen sich einfach der Masse an.'),
    ('Rassismus', 'Hatespeech',
     'Rassismus im Netz meint die Abwertung, Ausgrenzung oder Angriffe auf Menschen aufgrund ihrer '
     '(zugeschriebenen) Herkunft, Hautfarbe, Sprache, Religion oder Kultur. Er zeigt sich z.B. in '
     'Kommentaren, Memes, Hashtags oder gezielten Angriffen auf Einzelpersonen. Oft werden dabei '
     'Vorurteile und Stereotype verbreitet, die ganze Gruppen abwerten.'),
    ('Frauenhass', 'Hatespeech',
     'Frauenhass (Misogynie) beschreibt Hass, Abwertung und Gewalt gegen Frauen und Mädchen, weil '
     'sie Frauen sind. Online äußert sich das z.B. in sexistischen Beleidigungen, '
     'Vergewaltigungsdrohungen, abwertenden Kommentaren über das Aussehen oder dem Versuch, Frauen '
     'aus öffentlichen Debatten zu drängen. Besonders häufig betroffen sind Frauen, die sich '
     'öffentlich äußern, z.B. Politikerinnen, Journalistinnen oder Aktivistinnen.'),
    ('Diskriminierung', 'Hatespeech',
     'Diskriminierung meint die Benachteiligung oder Herabsetzung von Menschen aufgrund bestimmter '
     '(zugeschriebener) Merkmale wie Herkunft, Geschlecht, sexueller Orientierung, '
     'geschlechtlicher Identität, Religion, Alter oder Behinderung. Im digitalen Raum kann das '
     'durch abwertende Inhalte, gezielten Ausschluss oder auch durch Algorithmen passieren, die '
     'bestimmte Gruppen benachteiligen.'),
    ('Entmenschlichung', 'Hatespeech',
     'Bei der Entmenschlichung wird Menschen oder Gruppen ihre Menschlichkeit abgesprochen, z.B. '
     'durch Vergleiche mit Tieren, Ungeziefer, Krankheiten oder Gegenständen. Entmenschlichende '
     'Sprache senkt die Hemmschwelle für Gewalt und ist oft ein Baustein gezielter Hetze.'),
    ('Ortung', 'Cyberstalking',
     'Bei der digitalen Ortung wird der Aufenthaltsort einer Person heimlich verfolgt, z.B. über '
     'geteilte Standorte, Tracking-Apps, Spionage-Software auf dem Handy (Stalkerware) oder '
     'versteckte GPS-Tracker. Betroffene merken oft lange nicht, dass sie überwacht werden.'),
    ('Spam', 'Cyberstalking',
     'Spam bezeichnet das massenhafte, unerwünschte Zusenden von Nachrichten, Anrufen, E-Mails '
     'oder Kommentaren. Im Zusammenhang mit Cyberstalking dient das Überfluten dazu, Betroffene '
     'unter Druck zu setzen, einzuschüchtern und ihnen zu zeigen, dass sie nicht in Ruhe gelassen '
     'werden.'),
    ('Belästigung', 'Cyberstalking',
     'Digitale Belästigung meint das wiederholte, unerwünschte Kontaktieren oder Bedrängen einer '
     'Person, z.B. durch Nachrichten, Kommentare oder Anrufe. Häufig legen Täter*innen neue '
     'Accounts an, wenn sie blockiert wurden. Die Grenzen der Betroffenen werden dabei bewusst '
     'ignoriert.'),
    ('Doxxing', 'Datenmissbrauch',
     'Beim Doxxing werden persönliche Informationen einer Person gesammelt und ohne ihre '
     'Zustimmung im Netz veröffentlicht, z.B. Wohnadresse, Telefonnummer, Arbeitsplatz oder Namen '
     'von Angehörigen. Der Begriff kommt von "Docs" (Dokumente). Ziel ist meist, Betroffene '
     'einzuschüchtern, bloßzustellen oder andere dazu zu bringen, sie auch offline zu bedrängen. '
     'Das gefährdende Verbreiten persönlicher Daten kann in Deutschland strafbar sein.'),
    ('Fake-Profil', 'Datenmissbrauch',
     'Ein Fake-Profil ist ein gefälschter Account in sozialen Netzwerken oder auf anderen '
     'Plattformen. Es wird entweder unter einer erfundenen Identität oder im Namen einer realen '
     'Person (z.B. mit ihren Fotos und ihrem Namen) angelegt. Fake-Profile werden genutzt, um '
     'andere zu täuschen, Kontakt zu erschleichen, Betroffene in Verruf zu bringen oder Hass zu '
     'verbreiten.'),
    ('Phishing', 'Datenmissbrauch',
     'Beim Phishing versuchen Täter*innen, über gefälschte E-Mails, SMS, Nachrichten oder '
     'Webseiten an persönliche Daten wie Passwörter, Zugangs- oder Bankdaten zu kommen. Die '
     'Nachrichten wirken oft täuschend echt, z.B. als kämen sie von der Bank, einem Paketdienst '
     'oder einer Plattform.'),
    ('Identitätsmissbrauch', 'Datenmissbrauch',
     'Beim Identitätsmissbrauch nutzt jemand die persönlichen Daten einer anderen Person, um in '
     'ihrem Namen aufzutreten, z.B. um Accounts anzulegen, Waren zu bestellen, Verträge '
     'abzuschließen oder Nachrichten zu verschicken. Betroffene können dadurch finanziellen '
     'Schaden erleiden und ihr Ruf kann beschädigt werden.'),
    ('Bildbasierte Gewalt', 'Bildmissbrauch',
     'Bildbasierte (sexualisierte) Gewalt meint das Aufnehmen, Verbreiten oder das Drohen mit der '
     'Verbreitung intimer Bilder oder Videos ohne Einverständnis der abgebildeten Person. Dazu '
     'zählen z.B. heimliche Aufnahmen, das Weiterleiten von Nacktbildern nach einer Trennung oder '
     'gefälschte Nacktbilder. Statt "Revenge Porn" wird heute meist von bildbasierter '
     'sexualisierter Gewalt gesprochen, weil der Begriff den Betroffenen keine Mitschuld '
     'unterstellt.'),
    ('Deepfakes', 'Bildmissbrauch',
     'Deep Fakes sind mit Künstlicher Intelligenz erzeugte oder veränderte Bilder, Videos oder '
     'Tonaufnahmen, die täuschend echt wirken. Sie zeigen Menschen in Situationen, in denen sie '
     'nie waren, oder lassen sie Dinge sagen, die sie nie gesagt haben. Besonders häufig werden '
     'damit gefälschte Nacktbilder oder pornografische Videos realer Personen erstellt, meist von '
     'Frauen.'),
    ('Face-Swap', 'Bildmissbrauch',
     'Beim Face-Swap wird das Gesicht einer Person per App oder KI in ein anderes Bild oder Video '
     'eingesetzt. Was als Spaß-Filter bekannt ist, wird auch missbraucht, um Menschen in '
     'Situationen zu zeigen, in denen sie nie waren, z.B. in pornografischen Inhalten. Face-Swaps '
     'sind eine Form von Deep Fakes.'),
    ('Sextortion', 'Sexualisierte Gewalt',
     'Sextortion setzt sich aus "Sex" und "Extortion" (Erpressung) zusammen. Täter*innen erpressen '
     'Betroffene mit intimen Bildern oder Videos, die sie vorher erschlichen, heimlich aufgenommen '
     'oder gefälscht haben. Sie drohen mit der Veröffentlichung, wenn kein Geld gezahlt wird oder '
     'keine weiteren Aufnahmen geschickt werden.'),
    ('Romance Scam', 'Sexualisierte Gewalt',
     'Beim Romance Scam (Liebesbetrug) täuschen Täter*innen über Fake-Profile auf '
     'Dating-Plattformen oder in sozialen Netzwerken eine Liebesbeziehung vor. Wenn genug '
     'Vertrauen da ist, bitten sie unter Vorwänden um Geld oder erschleichen intime Bilder, mit '
     'denen sie die Betroffenen später erpressen können.'),
    ('Cybergrooming', 'Sexualisierte Gewalt',
     'Beim Cybergrooming nehmen Erwachsene über soziale Netzwerke, Messenger oder Online-Spiele '
     'gezielt Kontakt zu Kindern und Jugendlichen auf, um Vertrauen aufzubauen und sie sexuell zu '
     'missbrauchen, online oder bei einem Treffen. Täter*innen geben sich dabei oft als '
     'Gleichaltrige aus. Cybergrooming ist in Deutschland strafbar.')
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
     'Berät Betroffene von digitaler Gewalt kostenlos, hilft beim Sichern von Beweisen und beim Melden. Kann in manchen Fällen die Kosten für ein Gerichtsverfahren übernehmen.'),
    ('Hilfetelefon Gewalt gegen Frauen', 'https://www.hilfetelefon.de',
     'Rund um die Uhr erreichbar unter 116 016, kostenlos und anonym, auch per Chat und in vielen Sprachen. Für Frauen und ihr Umfeld, auch bei Stalking und Gewalt im Netz.'),
    ('aktiv gegen digitale Gewalt (bff)', 'https://www.aktiv-gegen-digitale-gewalt.de',
     'Erklärt, wie digitale Gewalt funktioniert und wie du dich schützen kannst, z.B. wenn dein Handy überwacht wird. Vermittelt Frauenberatungsstellen in deiner Nähe.'),
    ('JUUUPORT', 'https://www.juuuport.de/beratung',
     'Junge Ehrenamtliche beraten junge Menschen online bei Cybermobbing, Hass und Stress im Netz. Kostenlos und anonym.'),
    ('Nummer gegen Kummer', 'https://www.nummergegenkummer.de',
     'Kinder und Jugendliche erreichen unter 116 111 kostenlos und anonym jemanden zum Reden, auch online. Es gibt außerdem ein Elterntelefon.'),
    ('WEISSER RING', 'https://weisser-ring.de',
     'Unterstützt Menschen, die Opfer von Kriminalität und Gewalt geworden sind: unter 116 006, online oder persönlich, auch auf dem Weg zu Polizei und Gericht.'),
    ('StopNCII', 'https://stopncii.org/',
     'Hilft Erwachsenen, intime Bilder, die ohne Einverständnis geteilt werden oder werden könnten, auf teilnehmenden Plattformen sperren zu lassen. Die Bilder selbst verlassen dabei nicht dein Gerät.'),
    ('jugendschutz.net', 'https://www.jugendschutz.net/',
     'Hier kannst du Inhalte melden, die Kinder und Jugendliche gefährden, z.B. Cybergrooming oder sexualisierte Darstellungen. jugendschutz.net sorgt dafür, dass sie entfernt werden.'),
    ('Internet-Beschwerdestelle', 'https://www.internet-beschwerdestelle.de/',
     'Hier kannst du rechtswidrige Inhalte im Netz melden, auch anonym, z.B. Hetze, Gewaltdarstellungen oder Darstellungen sexuellen Missbrauchs.')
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
