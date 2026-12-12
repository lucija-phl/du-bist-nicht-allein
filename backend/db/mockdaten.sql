-- Laden: python -m scripts.reset_db --mockdaten (setzt die DB vorher neu auf)
-- 125 erfundene Geschichten zum Testen von Grafiken und Frontend.
-- Mockdaten fuer das neue Schema (generiert). Voraussetzung: seed.sql ist gelaufen.
-- Zuordnung ueber Namen; der Check unten bricht ab, falls ein Name nicht existiert.

BEGIN;

-- Selbst eingetragene Kategorien (oeffentlich als "Sonstige")
INSERT INTO category (name, user_created, approved) VALUES ('Missbrauch von Verträgen & Bestellungen', true, false) ON CONFLICT DO NOTHING;
INSERT INTO category (name, user_created, approved) VALUES ('Smart-Home-Manipulation', true, false) ON CONFLICT DO NOTHING;

-- Check: alle verwendeten Auswahlwerte muessen existieren
DO $$
DECLARE missing TEXT;
BEGIN
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['andere', 'divers', 'männlich', 'nicht-binär', 'weiblich']) v
    WHERE NOT EXISTS (SELECT 1 FROM gender t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'gender: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['14-17', '18-29', '30-39', '40-49', 'Ab 50', 'Unter 14']) v
    WHERE NOT EXISTS (SELECT 1 FROM age_group t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'age_group: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['Die Person ist mein*e (Ex-)Partner*in', 'Die Person/en ist/sind für mich fremd.', 'Ich bin der/den Person/en schon einmal persönlich begegnet.', 'Ich kenne die Person/en gut aus dem digitalen Raum.']) v
    WHERE NOT EXISTS (SELECT 1 FROM perpetrator_relation t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'perpetrator_relation: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['<1 Jahr', '<1 Monat', '<1 Woche', '<2 Jahre', '<6 Monate', '>2 Jahre']) v
    WHERE NOT EXISTS (SELECT 1 FROM time_since t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'time_since: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['einmaliges Erlebnis', 'etwa 1x/Woche', 'mehrmals pro Monat', 'mehrmals pro Woche', 'seltener', 'täglich']) v
    WHERE NOT EXISTS (SELECT 1 FROM frequency t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'frequency: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['Andere', 'Familie', 'Freund*innen', 'Hilfsorganisation', 'Jugendamt', 'Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'Polizei']) v
    WHERE NOT EXISTS (SELECT 1 FROM help_source t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'help_source: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['hat es noch schlimmer gemacht', 'hat geholfen', 'hat nicht geholfen', 'nicht in Anspruch genommen']) v
    WHERE NOT EXISTS (SELECT 1 FROM help_rating t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'help_rating: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['Discord', 'Facebook', 'Instagram', 'LinkedIn', 'Online Spiele', 'Only Fans', 'Pornographische Websites', 'Reddit', 'Snapchat', 'TikTok', 'WhatsApp', 'X (ehem. Twitter)', 'YouTube']) v
    WHERE NOT EXISTS (SELECT 1 FROM platform t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'platform: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['Bildbasierte sexualisierte Gewalt', 'Cybergrooming', 'Cybermobbing', 'Cyberstalking & Überwachung', 'Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung', 'Missbrauch von Verträgen & Bestellungen', 'Sextortion', 'Smart-Home-Manipulation', 'Sonstige']) v
    WHERE NOT EXISTS (SELECT 1 FROM category t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'category: fehlende Werte: %', missing; END IF;
END $$;

-- Geschichte 1
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Online-Spielen wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten vereinzelt. Hilfe fand ich schließlich bei meiner Familie.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-06-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 2
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex kontrollierte während und nach der Beziehung meine Geräte per Spyware und erzwungenen Passwörtern. Er manipulierte sogar Vernetzungen in meiner Wohnung und erstellte Diffamierungs-Profile. Zudem entstand finanzieller Schaden. Die Kombination aus Anzeige, Rufnummerntausch und Schutzberatung half mir aus der Krise.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-06-03')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Doxxing & Identitätsmissbrauch', 'Sonstige'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 3
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung von meinem Ex-Partner hörte der Terror nicht auf. Er nutzte Facebook, um meinen Standort zu überwachen und schickte mir wöchentlich unzählige Nachrichten. Er wusste genau, wo ich mich aufhielt. Erst als ich mich an das Jugendamt wandte, konnte ich schrittweise Sicherheit zurückgewinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-06-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 4
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Aufgrund meiner Äußerungen auf YouTube geriet ich in das Visier einer Gruppe, die mich systematisch mit Hatespeech und Vernichtungswünschen überschüttete. Ich habe mich temporär zurückgezogen und das Jugendamt kontaktiert.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-06-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 5
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach einer Auseinandersetzung wurden meine private Adresse, Handynummer und persönliche Dokumente ohne meine Zustimmung auf YouTube veröffentlicht. Ich erhielt vereinzelt Hassnachrichten und Anrufe von Fremden. Schließlich half mir die Polizei.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-06-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 6
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Freund akzeptierte den Beziehungsstatus nicht. Er verschaffte sich unbefugt Zugang zu meinen Accounts, erstellte Fake-Profile mit meinen Kontaktdaten und drohte mir in unzähligen Nachrichten. Schließlich verbreitete er intime Bilder im Netz. Das hat mich isoliert und körperlich krank gemacht. Mit Unterstützung einer Beratungsstelle, einer Polizeianzeige und neuen Nummern konnte ich mich schrittweise befreien.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-06-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt', 'Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 7
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten wöchentlich. Hilfe habe ich mir bisher keine geholt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-06-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit');

-- Geschichte 8
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein aktueller Freund verlangt die Einsicht in mein Smartphone und hat erzwungen, dass ich ihm alle Passwörter gebe. Er kontrolliert regelmäßig meine Konten. Noch gab es keine schweren Erpressungen, aber die soziale Isolation nimmt zu und ich fühle mich unwohl.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 9
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Mann spionierte mein Smartphone mit GPS-Software aus und erstellte gefälschte Profile im Internet, um mich bei meinem Arbeitgeber [PERSON] und Freunden schlechtzumachen. Außerdem schickte er mir bedrohliche Mails. Erst mit Hilfe der Polizei, Sperrung der Konten und Beratung hörte das Stalking auf.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 10
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung von meinem Ex-Partner hörte der Terror nicht auf. Er nutzte Xing, um meinen Standort zu überwachen und schickte mir mehrmals pro Woche unzählige Nachrichten. Er wusste genau, wo ich mich aufhielt. Erst als ich mich an eine andere Stelle wandte, konnte ich schrittweise Sicherheit zurückgewinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 11
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein aktueller Partner kontrolliert mein gesamtes digitales Leben. Er erzwang meine Passwörter, liest alle meine Nachrichten und manipuliert sogar die Smart-Home-Geräte in unserer Wohnung, um mich einzuschüchtern. Er droht mir damit, private intime Fotos zu verbreiten, wenn ich gehe. Wegen der finanziellen Abhängigkeit und ständigen Angst habe ich bisher noch keine Anzeige erstattet, aber ich suche heimlich Hilfe bei einer Beratung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-07-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Sextortion', 'Smart-Home-Manipulation'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 12
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten wöchentlich. Hilfe fand ich schließlich bei einer Lehrerin.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-07-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 13
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X wurde ich unter falschen Vorwänden von einem Kontakt angeschrieben, der versuchte, mich emotional abhängig zu machen und intimes Material zu erpressen. Ich habe den Kontakt blockiert und eine andere Stelle informiert.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming', 'Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 14
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner [PERSON] stellte private Informationen und vertrauliche Nachrichten von mir öffentlich auf TikTok. Ich fühlte mich schutzlos und bedroht. Seit einem Monat kämpfe ich mit den Folgen und habe Unterstützung bei einer anderen Stelle gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-07-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 15
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Jemand hat Fotos von meinem Profil auf Online-Spielen genommen und mithilfe von KI gefälschte Nacktbilder von mir erstellt. Diese gefälschten Bilder wurden dann weiterverbreitet. Der Schock war riesig. Ich habe sofort eine andere Stelle eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 16
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf pornografischen Websites tauchte plötzlich ein gefälschtes Video von mir auf, das mich in einer kompromittierenden Situation zeigte. Es war ein Deepfake, erstellt von einer unbekannten Person. Ich schämte mich zutiefst und suchte Hilfe bei einer anderen Stelle.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-07-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 17
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp tauchte plötzlich ein gefälschtes Video von mir auf, das mich in einer kompromittierenden Situation zeigte. Es war ein Deepfake, erstellt von meinem Ex-Partner. Ich schämte mich zutiefst und suchte Hilfe bei einer Hilfsorganisation.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 18
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf TikTok wurde ich Opfer einer massiven Hasskampagne. Unter meinen Beiträgen wurden wöchentlich beleidigende, frauenfeindliche und bedrohliche Kommentare hinterlassen. Ich fühlte mich psychisch extrem belastet und suchte Hilfe bei dem Jugendamt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-07-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 19
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp wurden meine Kontaktdaten und mein Arbeitsort geleakt mit dem Aufruf, mich zu belästigen. Es war eine extrem belastende Situation. Ich wandte mich an meine Familie.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-26')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 20
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner stellte private Informationen und vertrauliche Nachrichten von mir öffentlich auf Xing. Ich fühlte mich schutzlos und bedroht. An eine Stelle habe ich mich bisher nicht gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-28')
  RETURNING id)
INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung');

-- Geschichte 21
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ein Bekannter aus dem Online-Umfeld stellte mir nach und drohte mir mit der Veröffentlichung gefälschter intimer Bilder. Er erstellte Hetz-Profile mit meinem Namen. Die seelische Belastung war enorm. Durch eine Anzeige bei der Polizei und konsequente Unterstützung durch eine Beratungsstelle konnte die Person ermittelt werden.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion', 'Bildbasierte sexualisierte Gewalt', 'Doxxing & Identitätsmissbrauch'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 22
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit einem halben Jahr werde ich auf Xing gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an eine Hilfsorganisation gewendet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 23
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Snapchat wurden systematisch Gerüchte und Unwahrheiten über mich verbreitet, um mein soziales Umfeld gegen mich aufzuhetzen. Mein Ex-Partner nutzte gefälschte Accounts dafür. Ich wandte mich verzweifelt an die Polizei.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing', 'Doxxing & Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 24
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Freund verfolgte mich mit GPS-Tracking und erstellte Fake-Profile, auf denen er intime Fotos von mir hochlud. Die Drohnachrichten kamen stündlich. Nach einer Anzeige bei der Polizei, Unterstützung durch das Frauenhaus und einer neuen Nummer konnte der Täter gestoppt werden.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Bildbasierte sexualisierte Gewalt', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 25
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf LinkedIn wurde ich Opfer einer massiven Hasskampagne. Unter meinen Beiträgen wurden monatlich beleidigende, frauenfeindliche und bedrohliche Kommentare hinterlassen. Bisher habe ich mit niemandem darüber gesprochen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn');

-- Geschichte 26
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit einem halben Jahr werde ich auf Instagram gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an eine Hilfsorganisation gewendet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 27
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Mann [PERSON] hatte zu Beziehungszeiten alle meine Passwörter abgepresst. Nach der Scheidung nutzte er dies, um in meinem Namen kostenpflichtige Verträge und Bestellungen im Internet aufzugeben. Dazu kamen ständige Droh-E-Mails. Die finanziellen Schäden waren enorm und führten zu Schlafstörungen. Nach einem vollständigen Passwortwechsel und Beratung konnte ich die Verträge anfechten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Missbrauch von Verträgen & Bestellungen', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 28
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf pornografischen Websites wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten täglich. Hilfe habe ich mir bisher keine geholt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites');

-- Geschichte 29
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf YouTube wurde ich von einem Fremden gestalkt, der immer wieder neue Fake-Profile erstellte. Er wusste persönliche Details über mein Leben. Die Stalking-Versuche laufen seit einem Jahr. Unterstützung fand ich bei einer Hilfsorganisation.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Doxxing & Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 30
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Facebook wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten täglich. Hilfe fand ich schließlich bei meinen Freundinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 31
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf pornografischen Websites wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten wöchentlich. Hilfe fand ich schließlich bei einer Hilfsorganisation.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 32
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit zwei Jahren werde ich auf Facebook gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Bisher habe ich mit niemandem darüber gesprochen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook');

-- Geschichte 33
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X wurden meine Kontaktdaten und mein Arbeitsort in [ORT] geleakt mit dem Aufruf, mich zu belästigen. Es war eine extrem belastende Situation. Ich wandte mich an eine andere Stelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-18')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 34
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde über Snapchat Opfer von Cyber-Stalking. Mein Standort und meine Posts wurden permanent überwacht. Seit einem Jahr leide ich unter Ängsten und habe schließlich Hilfe bei dem Jugendamt gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 35
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Only Fans wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten vereinzelt. Hilfe fand ich schließlich bei einer Lehrerin.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 36
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Im Chat auf WhatsApp suchte ein Fremder gezielt Kontakt zu mir. Er schickte mir Geschenke in Spielen und verlangte im Gegenzug private Bilder. Meine Eltern und eine Hilfsorganisation haben mir geholfen, den Kontakt abzubrechen.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 37
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Instagram wurde ich Opfer einer massiven Hasskampagne. Unter meinen Beiträgen wurden vereinzelt beleidigende, frauenfeindliche und bedrohliche Kommentare hinterlassen. Ich fühlte mich psychisch extrem belastet und suchte Hilfe bei meiner Familie.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 38
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Obwohl wir seit Monaten getrennt sind, lässt mich mein Ex-Partner nicht in Ruhe. Er kontrollierte mein Profil auf TikTok und schickte mir täglich Drohungen. Dass die Gewalt auch analog stattfand, machte mir enorme Angst. Ich habe Unterstützung bei einer anderen Stelle gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 39
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Im Chat auf TikTok suchte ein Fremder gezielt Kontakt zu mir. Er schickte mir Geschenke in Spielen und verlangte im Gegenzug private Bilder. Meine Eltern und meine Freundinnen haben mir geholfen, den Kontakt abzubrechen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 40
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Onkel [PERSON] verschaffte sich Zugang zu meinen Accounts und erpresste Passwörter, um mich familiär unter Druck zu setzen. Er erstellte gefälschte Profile mit privaten Details. Die Situation ist weiterhin andauernd und sehr belastend, aber ich nutze inzwischen professionelle Beratung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Cyberstalking & Überwachung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 41
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner [PERSON] hat heimlich meine Zugänge auf Discord ausspioniert und meinen Standort nachverfolgt. Er kontrollierte jede meiner Aktivitäten. Seit einer Woche versuche ich mich zu schützen. Ich fühlte mich ständig beobachtet und wandte mich schließlich an das Jugendamt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 42
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X wurde ich Opfer einer massiven Hasskampagne. Unter meinen Beiträgen wurden täglich beleidigende, frauenfeindliche und bedrohliche Kommentare hinterlassen. Hilfe habe ich mir bisher keine geholt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)');

-- Geschichte 43
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner [PERSON] hat heimlich meine Zugänge auf Only Fans ausspioniert und meinen Standort nachverfolgt. Er kontrollierte jede meiner Aktivitäten. Seit einem Monat versuche ich mich zu schützen. Ich fühlte mich ständig beobachtet und wandte mich schließlich an eine andere Stelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 44
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Freund drohte mir mit der Weitergabe privater Fotos und nutzte meine Zugangsdaten, um in meinem Namen gefälschte Profile zu betreiben. Ich konnte die Accounts mit Hilfe des Supports sperren, wechselte meine SIM-Karte und ließ mich juristisch beraten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion', 'Doxxing & Identitätsmissbrauch'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 45
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit einem halben Jahr werde ich auf TikTok gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an eine Lehrerin gewendet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 46
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ehemann [PERSON] nutzt Stalking-Software und erzwungene Zugangsdaten, um mein Verhalten zu kontrollieren. Er schließt teure Online-Abo-Verträge über mein Konto ab und droht mir fortlaufend. Ich leide unter starken gesundheitlichen Folgen und habe mich verdeckt an eine Frauenberatungsstelle gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 47
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Aufgrund meiner Äußerungen auf TikTok geriet ich in das Visier einer Gruppe, die mich systematisch mit Hatespeech und Vernichtungswünschen überschüttete. Ich habe mich temporär zurückgezogen und das Jugendamt kontaktiert.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 48
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung stellte sich heraus, dass mein Ex-Partner intime Aufnahmen von mir gespeichert hatte, mit deren Veröffentlichung er mich erpresste. Er hatte zudem Zugriff auf meine Social-Media-Accounts. Ich veränderte meine Passwörter, wechselte die Nummer und schaltete eine Fachberatung ein.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-09-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion', 'Doxxing & Identitätsmissbrauch'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 49
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit einer Woche werde ich auf Snapchat gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an eine andere Stelle gewendet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-09-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 50
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Aufgrund meiner Äußerungen auf Reddit geriet ich in das Visier einer Gruppe, die mich systematisch mit Hatespeech und Vernichtungswünschen überschüttete. Ich habe mich temporär zurückgezogen und eine Hilfsorganisation kontaktiert.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 51
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach einer Auseinandersetzung wurden meine private Adresse, Handynummer und persönliche Dokumente ohne meine Zustimmung auf Instagram veröffentlicht. Ich erhielt wöchentlich Hassnachrichten und Anrufe von Fremden. An eine Stelle habe ich mich bisher nicht gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-09-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram');

-- Geschichte 52
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine unbekannte Person stellte private Informationen und vertrauliche Nachrichten von mir öffentlich auf TikTok. Ich fühlte mich schutzlos und bedroht. Seit zwei Jahren kämpfe ich mit den Folgen und habe Unterstützung bei dem Jugendamt gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 53
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner erstellte ein Deepfake-Foto von mir und drohte, es an meine Familie und meinen Arbeitgeber zu schicken. Diese digitale Demütigung hat mich schwer belastet. Ich wandte mich an meine Familie.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-09-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt', 'Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 54
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Jemand hat Fotos von meinem Profil auf Reddit genommen und mithilfe von KI gefälschte Nacktbilder von mir erstellt. Diese gefälschten Bilder wurden dann weiterverbreitet. Der Schock war riesig. Ich habe sofort das Jugendamt eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 55
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person aus meinem Umfeld verfolgt mich systematisch über pornografischen Websites. Monatlich erhalte ich beängstigende Nachrichten und Kontrollversuche. Ich habe meine Passwörter geändert und mich an eine Hilfsorganisation gewandt.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-09-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 56
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In meiner Partnerschaft gibt es keine digitale Privatsphäre. Er verlangt alle Passwörter, ortet mein Smartphone via GPS und durchsucht täglich meine Chats. Wenn ich Widerstand leiste, droht er mir. Ich ziehe mich von Freunden zurück und leide unter Dauerstress. Aktuell befinde ich mich in Erstberatung, um Wege aus dieser Situation zu finden.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 57
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Facebook wurden meine Kontaktdaten und mein Arbeitsort in [ORT] geleakt mit dem Aufruf, mich zu belästigen. Es war eine extrem belastende Situation. Bisher habe ich mit niemandem darüber gesprochen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-18')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook');

-- Geschichte 58
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf TikTok wurde ich Opfer einer massiven Hasskampagne. Unter meinen Beiträgen wurden vereinzelt beleidigende, frauenfeindliche und bedrohliche Kommentare hinterlassen. Ich fühlte mich psychisch extrem belastet und suchte Hilfe bei einer Lehrerin.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 59
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Jemand hat Fotos von meinem Profil auf WhatsApp genommen und mithilfe von KI gefälschte Nacktbilder von mir erstellt. Diese gefälschten Bilder wurden dann weiterverbreitet. Der Schock war riesig. Ich habe sofort meine Familie eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 60
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person aus meinem Umfeld verfolgt mich systematisch über Reddit. Täglich erhalte ich beängstigende Nachrichten und Kontrollversuche. Hilfe habe ich mir bisher keine geholt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit');

-- Geschichte 61
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit einer Woche werde ich auf LinkedIn gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an meine Familie gewendet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 62
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person aus meinem Umfeld verfolgt mich systematisch über WhatsApp. Vereinzelt erhalte ich beängstigende Nachrichten und Kontrollversuche. Ich habe meine Passwörter geändert und mich an meine Familie gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 63
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde über Snapchat Opfer von Cyber-Stalking. Mein Standort und meine Posts wurden permanent überwacht. Seit einem Monat leide ich unter Ängsten und habe schließlich Hilfe bei dem Jugendamt gesucht.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-09-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 64
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp wurde ich von einem Fremden gestalkt, der immer wieder neue Fake-Profile erstellte. Er wusste persönliche Details über mein Leben. Die Stalking-Versuche laufen seit zwei Jahren. An eine Stelle habe ich mich bisher nicht gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-03')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Doxxing & Identitätsmissbrauch'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp');

-- Geschichte 65
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung von meinem Ex-Partner hörte der Terror nicht auf. Er nutzte Only Fans, um meinen Standort zu überwachen und schickte mir vereinzelt unzählige Nachrichten. Er wusste genau, wo ich mich aufhielt. Erst als ich mich an eine Lehrerin wandte, konnte ich schrittweise Sicherheit zurückgewinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 66
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ein Online-Kontakt, den ich über Instagram kennengelernt habe, begann mich auf Schritt und Tritt zu verfolgen. Er schrieb mir täglich Nachrichten und drohte mir. Ich wusste nicht mehr weiter und bat meine Freundinnen um Hilfe.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 67
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Snapchat wurden systematisch Gerüchte und Unwahrheiten über mich verbreitet, um mein soziales Umfeld gegen mich aufzuhetzen. Ein Online-Kontakt nutzte gefälschte Accounts dafür. Ich wandte mich verzweifelt an meine Familie.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing', 'Doxxing & Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 68
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten mehrmals pro Woche. Hilfe fand ich schließlich bei meinen Freundinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-10-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 69
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung von meinem Ex-Partner hörte der Terror nicht auf. Er nutzte X, um meinen Standort zu überwachen und schickte mir mehrmals pro Woche unzählige Nachrichten. Er wusste genau, wo ich mich aufhielt. Erst als ich mich an die Polizei wandte, konnte ich schrittweise Sicherheit zurückgewinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-10-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 70
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt auf Discord regelmäßig hasserfüllte Nachrichten und Abwertungen bezüglich meiner Person. Die Angriffe dauern seit mehr als zwei Jahren an. Schließlich holte ich mir Unterstützung bei einer Lehrerin.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 71
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person erschlich sich auf Facebook mein Vertrauen und versuchte mich zu intimen Handlungen vor der Kamera zu drängen. Ich habe den Vorfall gemeldet und Hilfe bei einer Lehrerin gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 72
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Only Fans wurde ich unter falschen Vorwänden von einem Kontakt angeschrieben, der versuchte, mich emotional abhängig zu machen und intimes Material zu erpressen. Bisher habe ich mit niemandem darüber gesprochen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming', 'Sextortion'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans');

-- Geschichte 73
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Online-Spielen wurde eine Gruppe erstellt, in der beleidigende Memes und herabwürdigende Kommentare über mich geteilt wurden. Die Mobbing-Attacken erfolgten einmalig. Hilfe fand ich schließlich bei meinen Freundinnen.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-10-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 74
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach dem Aus der Beziehung wurde mein Leben digital ruiniert. Mein Ex-Partner spionierte mich per Spyware aus, kaperte meine E-Mails, verbreitete intime Fotos und legte gefälschte Profile an, auf denen er mich verleumdete. Es gab auch wirtschaftliche Einbußen. Erst der Weg zur Polizei, ein Rufnummernwechsel und der Schutz im Frauenhaus brachten die Rettung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-10-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Bildbasierte sexualisierte Gewalt', 'Doxxing & Identitätsmissbrauch'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 75
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Als ich auf Online-Spielen unterwegs war, schrieb mich eine ältere Person an, die sich zunächst als Gleichaltrige ausgab. Nach und nach wurde der Ton immer drängender und es wurden intime Fotos gefordert. Ich habe mich schließlich vertrauensvoll an meine Freundinnen gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 76
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf LinkedIn wurde ich unter falschen Vorwänden von einem Kontakt angeschrieben, der versuchte, mich emotional abhängig zu machen und intimes Material zu erpressen. Ich habe den Kontakt blockiert und die Polizei informiert.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming', 'Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 77
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf YouTube wurden meine Kontaktdaten und mein Arbeitsort geleakt mit dem Aufruf, mich zu belästigen. Es war eine extrem belastende Situation. Ich wandte mich an meine Freundinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-10-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 78
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine ehemalige Partnerin kaperte nach der Trennung einen meiner Online-Accounts und erstellte ein Fake-Profil, um Gerüchte über mich zu streuen. Ich sperrte die Konten rasch und änderte die Zugangsdaten. Ein verbleibendes Unbehagen blieb, aber die Angriffe hörten auf.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-10-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'nicht in Anspruch genommen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 79
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner [PERSON] erstellte ein Deepfake-Foto von mir und drohte, es an meine Familie und meinen Arbeitgeber zu schicken. Diese digitale Demütigung hat mich schwer belastet. Ich wandte mich an meine Freundinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt', 'Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 80
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit mehr als zwei Jahren werde ich auf Snapchat gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an das Jugendamt gewendet.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-10-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 81
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Instagram wurden systematisch Gerüchte und Unwahrheiten über mich verbreitet, um mein soziales Umfeld gegen mich aufzuhetzen. [PERSON] aus meinem Umfeld nutzte gefälschte Accounts dafür. Ich wandte mich verzweifelt an eine Lehrerin.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing', 'Doxxing & Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 82
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp wurden meine Kontaktdaten und mein Arbeitsort geleakt mit dem Aufruf, mich zu belästigen. Es war eine extrem belastende Situation. Ich wandte mich an eine Hilfsorganisation.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-10-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 83
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Partner überwacht meine Standortdaten über Spyware und kontrolliert alle meine Geräte. Per Smart-Home regelt er aus der Ferne das Licht und die Temperatur, wenn ich alleine in unserer Wohnung in [ORT] bin, um Macht zu demonstrieren. Er droht mir täglich. Aus Angst habe ich noch keine rechtlichen Schritte eingeleitet, stehe aber in Kontakt mit einer Schutzeinrichtung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Smart-Home-Manipulation', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 84
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung kaperte mein Ex meine Konten, kaufte auf meinen Namen im Internet ein und verleumdete mich über Fake-Profile. Per GPS wusste er immer, wo ich war. Ich erstattete Anzeige, holte mir Hilfe im Frauenhaus und konnte den Spuk beenden.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Cyberstalking & Überwachung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 85
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner zog alle Register: Er nutzte GPS-Tracking, erpresste Passwörter, drohte mir, verbreitete Intimfotos, erstellte Fake-Profile und schloss Verträge auf meinen Namen ab. Er ruinierte mich finanziell und psychisch. Erst die Flucht ins Frauenhaus, ein kompletter Rufnummern- und Passwortwechsel sowie polizeiliche Ermittlungen beendeten den Albtraum.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Bildbasierte sexualisierte Gewalt', 'Doxxing & Identitätsmissbrauch'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 86
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person aus meinem Umfeld verfolgt mich systematisch über Xing. Einmal erhielt ich beängstigende Nachrichten und Kontrollversuche. Ich habe meine Passwörter geändert und mich an meine Freundinnen gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-03')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 87
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung von meinem Ex-Partner hörte der Terror nicht auf. Er nutzte YouTube, um meinen Standort zu überwachen und schickte mir wöchentlich unzählige Nachrichten. Er wusste genau, wo ich mich aufhielt. Erst als ich mich an das Jugendamt wandte, konnte ich schrittweise Sicherheit zurückgewinnen.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 88
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ein Ex-Partner verschaffte sich einmalig Zugang zu meiner E-Mail-Adresse und schickte mir beleidigende Nachrichten. Ich änderte umgehend alle Passwörter und holte mir bei einer Beratungsstelle Tipps zur digitalen Sicherheit.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 89
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person erschlich sich auf Only Fans mein Vertrauen und versuchte mich zu intimen Handlungen vor der Kamera zu drängen. Ich habe den Vorfall gemeldet und Hilfe bei meinen Freundinnen gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 90
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner [PERSON] hat heimlich meine Zugänge auf Discord ausspioniert und meinen Standort nachverfolgt. Er kontrollierte jede meiner Aktivitäten. Seit einer Woche versuche ich mich zu schützen. Ich fühlte mich ständig beobachtet und wandte mich schließlich an das Jugendamt.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 91
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner [PERSON] hat heimlich meine Zugänge auf Only Fans ausspioniert und meinen Standort nachverfolgt. Er kontrollierte jede meiner Aktivitäten. Seit mehr als zwei Jahren versuche ich mich zu schützen. Ich fühlte mich ständig beobachtet und wandte mich schließlich an eine Hilfsorganisation.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 92
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde über Snapchat Opfer von Cyber-Stalking. Mein Standort und meine Posts wurden permanent überwacht. Seit einem Monat leide ich unter Ängsten und habe schließlich Hilfe bei einer Lehrerin gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 93
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ein Ex-Freund verschaffte sich Zugang zu meinen Social-Media-Konten und verschickte unter meinem Namen beleidigende Nachrichten, um Fake-Profile zu nähren und meinen Ruf zu schädigen. Er drohte mir fortlaufend. Ich änderte meine Konten, holte mir eine neue SIM-Karte und ließ mich fachlich beraten, woraufhin die Übergriffe aufhörten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 94
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Jemand hat Fotos von meinem Profil auf Facebook genommen und mithilfe von KI gefälschte Nacktbilder von mir erstellt. Diese gefälschten Bilder wurden dann weiterverbreitet. Der Schock war riesig. Hilfe habe ich mir bisher keine geholt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook');

-- Geschichte 95
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit wurde ich von einem Fremden gestalkt, der immer wieder neue Fake-Profile erstellte. Er wusste persönliche Details über mein Leben. Die Stalking-Versuche laufen seit mehr als zwei Jahren. Unterstützung fand ich bei einer Lehrerin.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Doxxing & Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 96
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner [PERSON] hat heimlich meine Zugänge auf Facebook ausspioniert und meinen Standort nachverfolgt. Er kontrollierte jede meiner Aktivitäten. Seit einem Jahr versuche ich mich zu schützen. Ich fühlte mich ständig beobachtet und wandte mich schließlich an eine andere Stelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 97
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach einer Auseinandersetzung wurden meine private Adresse, Handynummer und persönliche Dokumente ohne meine Zustimmung auf Reddit veröffentlicht. Ich erhielt täglich Hassnachrichten und Anrufe von Fremden. Schließlich half mir eine andere Stelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 98
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde über Instagram Opfer von Cyber-Stalking. Mein Standort und meine Posts wurden permanent überwacht. Seit einem Monat leide ich unter Ängsten und habe schließlich Hilfe bei der Polizei gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 99
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Obwohl wir seit Monaten getrennt sind, lässt mich mein Ex-Partner nicht in Ruhe. Er kontrollierte mein Profil auf Xing und schickte mir monatlich Drohungen. Dass die Gewalt auch analog stattfand, machte mir enorme Angst. Ich habe Unterstützung bei einer anderen Stelle gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-11-18')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 100
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit einer Woche werde ich auf YouTube gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an eine Hilfsorganisation gewendet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 101
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ein Online-Kontakt, den ich über pornografischen Websites kennengelernt habe, begann mich auf Schritt und Tritt zu verfolgen. Er schrieb mir täglich Nachrichten und drohte mir. Ich wusste nicht mehr weiter und bat die Polizei um Hilfe.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 102
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde über Online-Spielen Opfer von Cyber-Stalking. Mein Standort und meine Posts wurden permanent überwacht. Seit einem Monat leide ich unter Ängsten und habe schließlich Hilfe bei einer Hilfsorganisation gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 103
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner drohte mir massiv, erpresserische Nachrichten und Intimfotos zu veröffentlichen. Er nutzte Spyware und Fake-Profile, um mich sozial zu isolieren. Erst durch das Eingreifen der Polizei, das Ändern aller Daten und den Schutz einer Frauenberatungsstelle fand ich wieder Sicherheit.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion', 'Bildbasierte sexualisierte Gewalt', 'Cyberstalking & Überwachung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 104
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner wendete fast jede Form digitaler Gewalt an: Spyware, erzwungene Passwörter, Erpressung, Verbreitung intimer Fotos und Fake-Profile. Ich war seelisch und finanziell am Ende. Die Flucht ins Frauenhaus, polizeiliche Schutzanordnungen und neue digitale Identitäten gaben mir mein Leben zurück.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Bildbasierte sexualisierte Gewalt', 'Sextortion'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 105
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Aufgrund meiner Äußerungen auf Instagram geriet ich in das Visier einer Gruppe, die mich systematisch mit Hatespeech und Vernichtungswünschen überschüttete. Ich habe mich temporär zurückgezogen und meine Familie kontaktiert.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 106
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Obwohl wir seit Monaten getrennt sind, lässt mich mein Ex-Partner nicht in Ruhe. Er kontrollierte mein Profil auf Facebook und schickte mir täglich Drohungen. Dass die Gewalt auch analog stattfand, machte mir enorme Angst. Bisher habe ich mit niemandem darüber gesprochen.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Hassrede & Bedrohung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook');

-- Geschichte 107
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf pornografischen Websites wurden meine Kontaktdaten und mein Arbeitsort geleakt mit dem Aufruf, mich zu belästigen. Es war eine extrem belastende Situation. Ich wandte mich an meine Freundinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 108
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person aus meinem Umfeld erstellte ein Deepfake-Foto von mir und drohte, es an meine Familie und meinen Arbeitgeber zu schicken. Diese digitale Demütigung hat mich schwer belastet. Ich wandte mich an eine andere Stelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-11-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt', 'Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 109
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach einer Auseinandersetzung wurden meine private Adresse in [ORT], Handynummer und persönliche Dokumente ohne meine Zustimmung auf WhatsApp veröffentlicht. Ich erhielt einmalig Hassnachrichten und Anrufe von Fremden. Schließlich half mir meine Familie.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 110
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Jemand hat Fotos von meinem Profil auf Instagram genommen und mithilfe von KI gefälschte Nacktbilder von mir erstellt. Diese gefälschten Bilder wurden dann weiterverbreitet. Der Schock war riesig. Ich habe sofort die Polizei eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 111
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person aus meinem Umfeld verfolgt mich systematisch über Xing. Wöchentlich erhalte ich beängstigende Nachrichten und Kontrollversuche. Ich habe meine Passwörter geändert und mich an das Jugendamt gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 112
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt auf Facebook regelmäßig hasserfüllte Nachrichten und Abwertungen bezüglich meiner Person. Die Angriffe dauern seit mehr als zwei Jahren an. Schließlich holte ich mir Unterstützung bei einer Lehrerin.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 113
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt auf YouTube regelmäßig hasserfüllte Nachrichten und Abwertungen bezüglich meiner Person. Die Angriffe dauern seit einer Woche an. Schließlich holte ich mir Unterstützung bei meiner Familie.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 114
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Online-Spielen wurden systematisch Gerüchte und Unwahrheiten über mich verbreitet, um mein soziales Umfeld gegen mich aufzuhetzen. [PERSON] aus meinem Umfeld nutzte gefälschte Accounts dafür. Ich wandte mich verzweifelt an die Polizei.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing', 'Doxxing & Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 115
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung von meinem Ex-Partner hörte der Terror nicht auf. Er nutzte Snapchat, um meinen Standort zu überwachen und schickte mir mehrmals pro Woche unzählige Nachrichten. Er wusste genau, wo ich mich aufhielt. Erst als ich mich an meine Familie wandte, konnte ich schrittweise Sicherheit zurückgewinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 116
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit mehr als zwei Jahren werde ich auf YouTube gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an die Polizei gewendet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 117
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('[PERSON] aus meinem Umfeld erstellte ein Deepfake-Foto von mir und drohte, es an meine Familie und meinen Arbeitgeber zu schicken. Diese digitale Demütigung hat mich schwer belastet. Ich wandte mich an eine Hilfsorganisation.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-12-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt', 'Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 118
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person aus meinem Umfeld verfolgt mich systematisch über Xing. Täglich erhalte ich beängstigende Nachrichten und Kontrollversuche. Ich habe meine Passwörter geändert und mich an meine Freundinnen gewandt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-12-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 119
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Nach der Trennung von meinem Ex-Partner stand er plötzlich in [ORT] vor mir, an Orten, von denen er eigentlich nichts wissen konnte. Er hatte mir heimlich eine Stalking-App installiert und zuvor Passwörter erpresst. Im Internet legte er gefälschte Profile über mich an und bombardierte mich mit Drohungen. Ich hatte ständige Panikattacken. Erst als ich ins Frauenhaus flüchtete, meine SIM-Karte tauschte und Anzeige erstattete, fand der Terror ein Ende.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 120
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt auf LinkedIn regelmäßig hasserfüllte Nachrichten und Abwertungen bezüglich meiner Person. Die Angriffe dauern seit einer Woche an. Schließlich holte ich mir Unterstützung bei meinen Freundinnen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-12-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Hassrede & Bedrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 121
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In meiner jetzigen Partnerschaft installiert mein Freund [PERSON] heimlich Überwachungstools und schaltet per Smart-Home Geräte ab, um mich zu verunsichern. Er verlangt ständig meine Passwörter. Ich habe große Angst, traue mich aber bisher nicht zur Polizei. Ich stehe im Kontakt mit einer Beraterin.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-12-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cyberstalking & Überwachung', 'Smart-Home-Manipulation'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'nicht in Anspruch genommen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 122
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt plötzlich Rechnungen für Online-Bestellungen, die ich nie getätigt hatte. Mein Ex-Partner hatte mein Passwort erzwungen und Nutzerkonten gehackt. Einmalig schickte er mir massive Drohungen. Ich erstattete Anzeige, sperrte alle Zugänge und konnte den finanziellen Schaden mithilfe einer Frauenberatung regeln.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-12-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing & Identitätsmissbrauch', 'Missbrauch von Verträgen & Bestellungen'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen'), ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 123
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner erstellte ein Deepfake-Foto von mir und drohte, es an meine Familie und meinen Arbeitgeber zu schicken. Diese digitale Demütigung hat mich schwer belastet. Bisher habe ich mit niemandem darüber gesprochen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte sexualisierte Gewalt', 'Sextortion'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans');

-- Geschichte 124
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Als ich auf WhatsApp unterwegs war, schrieb mich eine ältere Person an, die sich zunächst als Gleichaltrige ausgab. Nach und nach wurde der Ton immer drängender und es wurden intime Fotos gefordert. Ich habe mich schließlich vertrauensvoll an meine Freundinnen gewandt.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-12-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 125
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit einem Jahr werde ich auf WhatsApp gezielt gedemütigt und aus sozialen Gruppen ausgeschlossen. Die ständigen Beschimpfungen haben mein Selbstwertgefühl zerstört. Ich habe mich an meine Familie gewendet.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybermobbing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

COMMIT;
