-- Laden: python -m scripts.reset_db --mockdaten (setzt die DB vorher neu auf)
-- 250 erfundene Geschichten zum Testen von Grafiken und Frontend (generiert).
-- Voraussetzung: seed.sql ist gelaufen (inkl. Haupt- und Unterkategorien).
-- story_category zeigt auf die Unterkategorie (bzw. direkt auf 'Sonstige').
-- Zuordnung ueber Namen; der Check unten bricht ab, falls ein Name nicht existiert.

BEGIN;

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
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['hat es noch schlimmer gemacht', 'hat geholfen', 'hat nicht geholfen']) v
    WHERE NOT EXISTS (SELECT 1 FROM help_rating t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'help_rating: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['Discord', 'Facebook', 'Instagram', 'LinkedIn', 'Online Spiele', 'Only Fans', 'Pornographische Websites', 'Reddit', 'Snapchat', 'TikTok', 'WhatsApp', 'X (ehem. Twitter)', 'YouTube']) v
    WHERE NOT EXISTS (SELECT 1 FROM platform t WHERE t.name = v);
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'platform: fehlende Werte: %', missing; END IF;
  SELECT string_agg(v, ', ') INTO missing FROM unnest(ARRAY['Ausgrenzung', 'Beleidigung', 'Belästigung', 'Bildbasierte Gewalt', 'Cybergrooming', 'Deepfakes', 'Diskriminierung', 'Doxxing', 'Entmenschlichung', 'Face-Swap', 'Fake-Profil', 'Frauenhass', 'Gewaltandrohung', 'Identitätsmissbrauch', 'Ortung', 'Phishing', 'Rassismus', 'Romance Scam', 'Sextortion', 'Shitstorm', 'Sonstige', 'Spam']) v
    WHERE NOT EXISTS (SELECT 1 FROM category t WHERE t.name = v
                        AND NOT EXISTS (SELECT 1 FROM category k WHERE k.parent_id = t.id));
  IF missing IS NOT NULL THEN RAISE EXCEPTION 'category: fehlende oder nicht waehlbare Werte: %', missing; END IF;
END $$;

-- Geschichte 1
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In unserer Gruppe auf X wurde ich gezielt isoliert und aus allen gemeinsamen Chats ausgeschlossen. Mein Ex-Partner hat alle anderen gegen mich aufgehetzt. Das tut bis heute weh.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-06-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 2
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Instagram tauchte ein Fake-Account von mir auf. Mein Ex-Partner hat dort meine Fotos hochgeladen und Unwahrheiten verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-06-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 3
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Spam auf LinkedIn hörte einfach nicht auf. Mein Ex-Partner schrieb mir wöchentlich und ließ mir keine ruhige Minute.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-06-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 4
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Xing wurde mein digitales Leben auf neuartige Weise sabotiert. Ein reiner Online-Kontakt blockierte mir den Zugang zu wichtigen Diensten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-06-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 5
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Doxxing in Online-Spielen hat mein Leben komplett auf den Kopf gestellt. Mein Ex-Partner hat meine Adresse veröffentlicht, weshalb ich niemanden um Hilfe bat.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-06-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele');

-- Geschichte 6
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Snapchat erlebte ich digitale Gewalt in Form von ständiger Manipulation und Konto-Sperrungen durch meinen Ex-Partner.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-06-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat');

-- Geschichte 7
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf OnlyFans gab es immer wieder diskriminierende Angriffe auf meine Person. Eine Person aus meinem persönlichen Umfeld hat mich öffentlich bloßgestellt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-06-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Diskriminierung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 8
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Discord wurde ein Gefühlsnetz gesponnen, das mich finanziell und emotional ruinierte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-06-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Romance Scam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 9
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Gegen mich wurde in Online-Spielen ein massiver Shitstorm entfacht. Ein reiner Online-Kontakt rief hunderte Fremde dazu auf, mich zu attackieren. Mein Posteingang lief über mit Hassnachrichten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-06-18')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele');

-- Geschichte 10
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf TikTok mit hunderten Nachrichten und Anrufen von einer Person aus meinem persönlichen Umfeld sprichwörtlich zugespamt. Selbst nach Blockieren erstellte er neue Konten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-06-18')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 11
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine Identität wurde auf pornografischen Websites gestohlen. Mein Ex-Partner [PERSON] schloss in meinem Namen Verträge ab und belästigte Kontakte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-06-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 12
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf pornografischen Websites wurde ich kontinuierlich von meinem Ex-Partner belästigt. Grenzen setzen musste ich ganz allein.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-06-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites');

-- Geschichte 13
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Identitätsmissbrauch auf Discord führte zu großen finanziellen und seelischen Schäden. Unterstützung holte ich mir bei dem Jugendamt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-06-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 14
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Snapchat wurde ich kontinuierlich von meinem Ex-Partner belästigt. Erst mit Hilfe von einer Lehrkraft konnte ich Grenzen setzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-06-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 15
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf TikTok veröffentlichte mein Ex-Partner meine private Wohnadresse und Telefonnummer. Ich bekam danach Drohanrufe von Unbekannten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-06-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 16
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Ex-Partner [PERSON] nutzte die Standortfunktion von X, um mein Bewegungsprofil zu überwachen. Ich musste mein Smartphone komplett zurücksetzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-06-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 17
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf TikTok mit hunderten Nachrichten und Anrufen von meinem Ex-Partner sprichwörtlich zugespamt. Selbst nach Blockieren erstellte er neue Konten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-06-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok');

-- Geschichte 18
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen wurde eine Hetzkampagne gestartet, um mich aus der Gruppe auszuschließen. Ich fühlte mich komplett einsam und hilflos.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-06-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 19
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Facebook wurde eine Hetzkampagne gestartet, um mich aus der Gruppe auszuschließen. Ich fühlte mich komplett einsam und hilflos.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-06-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 20
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Snapchat wurde ich kontinuierlich von einer unbekannten Person belästigt. Erst mit Hilfe von einer Lehrkraft konnte ich Grenzen setzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-06-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 21
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Rassistische Beleidigungen auf Reddit gehören leider zu meinem Alltag, aber der Vorfall mit einer Person aus meinem persönlichen Umfeld war besonders heftig.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-06-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Rassismus')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 22
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit erhielt ich ununterbrochen Kontaktversuche von einem reinen Online-Kontakt. Meine Benachrichtigungen liefen Tag und Nacht heiß.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-07-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit');

-- Geschichte 23
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Spam auf Reddit hörte einfach nicht auf. Eine Person aus meinem persönlichen Umfeld schrieb mir täglich und ließ mir keine ruhige Minute.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-07-03')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 24
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über LinkedIn wurde mir ein gefälschter Link geschickt. Meine Zugangsdaten wurden abgefangen und missbraucht.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-07-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 25
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf Facebook mit Vergleichen konfrontiert, die mich zutiefst entmenschlichten. Ein reiner Online-Kontakt hat jeglichen Respekt vermissen lassen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-07-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 26
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X geriet ich in eine Sextortion-Falle. Eine Person aus meinem persönlichen Umfeld verlangte Geld und intime Aufnahmen unter Androhung der Veröffentlichung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-07-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 27
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf Reddit Opfer von digitaler erpresserischer Nötigung mit intimen Fotos. Ich wandte mich schlussendlich an eine Lehrkraft.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-07-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 28
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die Kommentare auf Reddit von einer unbekannten Person waren absolut entmenschlichend. Mir wurde das Existenzrecht abgesprochen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 29
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit Wochen werde ich auf Facebook von einer Person aus meinem persönlichen Umfeld belästigt. Er akzeptiert kein Nein und verfolgt jeden meiner Schritte im Netz.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-07-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 30
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erlebte auf WhatsApp schwere Diskriminierung durch meinen Ex-Partner. Es wurden gezielt Vorurteile geschürt, um mich abzuwerten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-07-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Diskriminierung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 31
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X trat mein Ex-Partner [PERSON] als meine Person auf und ruinierte meinen Ruf bei Freunden und Kollegen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 32
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit wurden intimste Aufnahmen von mir verbreitet. Mein Ex-Partner [PERSON] wollte mich damit zerstören.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 33
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Gegen mich wurde auf Facebook ein massiver Shitstorm entfacht. Ein reiner Online-Kontakt rief hunderte Fremde dazu auf, mich zu attackieren. Mein Posteingang lief über mit Hassnachrichten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook');

-- Geschichte 34
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf LinkedIn tauchten Deepfake-Videos auf, die mich in kompromittierenden Situationen zeigten. Eine Person aus meinem persönlichen Umfeld streitet alles ab.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-07-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 35
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Instagram fand Cybergrooming statt. Ein reiner Online-Kontakt baute systematisch Kontakt auf, um mich sexuell auszubeuten.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 36
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Rassistische Beleidigungen auf Reddit gehören leider zu meinem Alltag, aber der Vorfall mit einem reinen Online-Kontakt war besonders heftig.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Rassismus')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 37
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die digitale Belästigung auf Facebook durch einen reinen Online-Kontakt nahm extrem überhand. Ich fühlte mich in meinem eigenen digitalen Raum nicht mehr sicher.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-07-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 38
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Durch Face-Swap in Online-Spielen wurde mein Aussehen missbraucht, um mich vor Bekannten bloßzustellen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-07-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 39
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine sensiblen Daten wurden auf LinkedIn geleakt. Ein reiner Online-Kontakt stellte meine Arbeitsstelle und Kontaktdaten online, um mich zu schädigen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 40
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Gesicht wurde auf Facebook in pornografisches Material hineineditiert. Eine Person aus meinem persönlichen Umfeld hat das Bild in Gruppen geteilt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-26')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook');

-- Geschichte 41
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Facebook wurde ich aufgrund meiner Herkunft rassistisch beleidigt und herabgewürdigt. Die Angriffe von einer Person aus meinem persönlichen Umfeld waren extrem verletzend.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-07-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Rassismus')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 42
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über pornografische Websites fand Cybergrooming statt. Mein Ex-Partner baute systematisch Kontakt auf, um mich sexuell auszubeuten.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-07-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 43
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über WhatsApp wurde ich von meinem Ex-Partner erpresst: Wenn ich keine weiteren intimen Bilder schicke, werden bestehende Fotos veröffentlicht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-07-31')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 44
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich habe Nachrichten auf Snapchat bekommen, in denen mir mit Prügel und Vernichtung gedroht wurde. Mein Ex-Partner wusste genau, wie er mir Angst machen kann. Ich habe eine Beratungsstelle eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-07-31')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 45
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Discord wurde ein Gefühlsnetz gesponnen, das mich finanziell und emotional ruinierte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Romance Scam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 46
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich stellte fest, dass ein reiner Online-Kontakt meinen genauen Standort über eine Spy-App auf YouTube verfolgte. Er tauchte plötzlich überall dort auf, wo ich war.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 47
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Innerhalb weniger Stunden rollte in Online-Spielen eine Hasswelle gegen mich. Es war unmöglich, mich alleine dagegen zu wehren.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele');

-- Geschichte 48
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über YouTube wurde mein Standort ohne mein Wissen permanent geortet. Eine Person aus meinem persönlichen Umfeld wusste immer, mit wem ich unterwegs war. Ich hatte ständig Angst.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 49
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Rassistische Beleidigungen in Online-Spielen gehören leider zu meinem Alltag, aber der Vorfall mit meinem Ex-Partner war besonders heftig.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-03')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Rassismus')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 50
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf Reddit öffentlich gedemütigt und wüst beschimpft. [PERSON] aus meinem persönlichen Umfeld hat systematisch versucht, meinen Ruf zu zerstören. Schließlich habe ich bei einer Beratungsstelle Unterstützung gesucht.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 51
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Snapchat wurde ich Opfer von Phishing. Mein Ex-Partner gelangte so an meine Passwörter und privaten Nachrichten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 52
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich stellte fest, dass ein reiner Online-Kontakt meinen genauen Standort über eine Spy-App auf pornografischen Websites verfolgte. Er tauchte plötzlich überall dort auf, wo ich war.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 53
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Innerhalb weniger Stunden rollte auf Snapchat eine Hasswelle gegen mich. Es war unmöglich, mich alleine dagegen zu wehren.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 54
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen tauchten Deepfake-Videos auf, die mich in kompromittierenden Situationen zeigten. Eine Person aus meinem persönlichen Umfeld streitet alles ab.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 55
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf YouTube geriet ich in eine Sextortion-Falle. Mein Ex-Partner verlangte Geld und intime Aufnahmen unter Androhung der Veröffentlichung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 56
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine Identität wurde auf Instagram gestohlen. Mein Ex-Partner schloss in meinem Namen Verträge ab und belästigte Kontakte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 57
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Es fing harmlos an, aber dann wurde ich auf LinkedIn täglich beleidigt. Eine Person aus meinem persönlichen Umfeld hat Kommentare unter meinen Beiträgen hinterlassen, die einfach nur verletzend waren.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn');

-- Geschichte 58
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Rassistische Beleidigungen auf Facebook gehören leider zu meinem Alltag, aber der Vorfall mit meinem Ex-Partner war besonders heftig.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Rassismus')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 59
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über TikTok wurde ich von einem reinen Online-Kontakt erpresst: Wenn ich keine weiteren intimen Bilder schicke, werden bestehende Fotos veröffentlicht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 60
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erlebte eine Kombination aus verschiedenen digitalen Übergriffen in Online-Spielen durch eine Person aus meinem persönlichen Umfeld, was mich stark belastete.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 61
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord täuschte mir eine unbekannte Person monatelang Liebe vor, um mich emotional abhängig zu machen und schließlich Geld zu verlangen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Romance Scam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 62
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Durch Face-Swap auf LinkedIn wurde mein Aussehen missbraucht, um mich vor Bekannten bloßzustellen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 63
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Unter meinem Namen wurde auf Discord ein gefälschtes Profil erstellt. Mein Ex-Partner nutzte es, um in meinem Namen peinliche Dinge zu schreiben.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 64
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf TikTok wurde eine Hetzkampagne gestartet, um mich aus der Gruppe auszuschließen. Ich fühlte mich komplett einsam und hilflos.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 65
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf TikTok wurde ich von meinem Ex-Partner wiederholt aufs Schärfste beleidigt und herabgewürdigt. Die Nachrichten kamen selten und haben mich psychisch massiv belastet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 66
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Instagram wurde eine Hetzkampagne gestartet, um mich aus der Gruppe auszuschließen. Ich fühlte mich komplett einsam und hilflos.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 67
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In unserer Gruppe auf WhatsApp wurde ich gezielt isoliert und aus allen gemeinsamen Chats ausgeschlossen. Mein Ex-Partner hat alle anderen gegen mich aufgehetzt. Das tut bis heute weh.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 68
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf OnlyFans verbreitete mein Ex-Partner Unwahrheiten über mich, was zu einer Welle von Hasskommentaren führte. Ich musste alle meine Accounts deaktivieren.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans');

-- Geschichte 69
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine Identität wurde auf Instagram gestohlen. Mein Ex-Partner [PERSON] schloss in meinem Namen Verträge ab und belästigte Kontakte.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 70
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf TikTok wurde ich aufgrund meiner Herkunft rassistisch beleidigt und herabgewürdigt. Die Angriffe von einer Person aus meinem persönlichen Umfeld waren extrem verletzend.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Rassismus'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok');

-- Geschichte 71
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf Discord öffentlich gedemütigt und wüst beschimpft. Mein Ex-Partner [PERSON] hat systematisch versucht, meinen Ruf zu zerstören. Schließlich habe ich bei der Polizei Unterstützung gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 72
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Online-Spiele wurde mein Standort ohne mein Wissen permanent geortet. Ein reiner Online-Kontakt wusste immer, mit wem ich unterwegs war. Ich hatte ständig Angst.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 73
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit wurde ich kontinuierlich von einer Person aus meinem persönlichen Umfeld belästigt. Erst mit Hilfe von meiner Familie konnte ich Grenzen setzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 74
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord versuchte eine ältere Person, mein Vertrauen zu gewinnen und intimste Fotos einzufordern. Zum Glück half mir eine Lehrkraft.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 75
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt auf pornografischen Websites eine Phishing-Nachricht von meinem Ex-Partner, woraufhin mein Account gehackt und sensible Daten entwendet wurden.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 76
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Xing wurde ich Opfer von Phishing. Ein reiner Online-Kontakt gelangte so an meine Passwörter und privaten Nachrichten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 77
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Gesicht wurde auf Snapchat in pornografisches Material hineineditiert. [PERSON] aus meinem persönlichen Umfeld hat das Bild in Gruppen geteilt.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 78
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erlebte auf YouTube schwere Diskriminierung durch einen reinen Online-Kontakt. Es wurden gezielt Vorurteile geschürt, um mich abzuwerten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Diskriminierung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 79
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ein reiner Online-Kontakt nutzte die Standortfunktion von Xing, um mein Bewegungsprofil zu überwachen. Ich musste mein Smartphone komplett zurücksetzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 80
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Als Jugendliche/r wurde ich auf X von einer Person aus meinem persönlichen Umfeld gezielt angeschrieben und zu sexuellen Handlungen vor der Kamera gedrängt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-18')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)');

-- Geschichte 81
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp erlebte ich Angriffe, die meine Würde als Mensch mit Füßen traten. Ich wandte mich schließlich an eine Beratungsstelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-18')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 82
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen schlug mir extremer misogyner Hass entgegen. Eine Person aus meinem persönlichen Umfeld bedrohte mich mit sexistischen Beleidigungen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Frauenhass')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 83
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Spam auf Reddit hörte einfach nicht auf. Ein reiner Online-Kontakt schrieb mir monatlich und ließ mir keine ruhige Minute.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-08-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 84
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Gegen mich wurde auf pornografischen Websites ein massiver Shitstorm entfacht. Mein Ex-Partner rief hunderte Fremde dazu auf, mich zu attackieren. Mein Posteingang lief über mit Hassnachrichten.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 85
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über OnlyFans wurde mein digitales Leben auf neuartige Weise sabotiert. Ein reiner Online-Kontakt blockierte mir den Zugang zu wichtigen Diensten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-08-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 86
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit verbreitete mein Ex-Partner [PERSON] Unwahrheiten über mich, was zu einer Welle von Hasskommentaren führte. Ich musste alle meine Accounts deaktivieren.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 87
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In unserer Gruppe auf X wurde ich gezielt isoliert und aus allen gemeinsamen Chats ausgeschlossen. Mein Ex-Partner hat alle anderen gegen mich aufgehetzt. Das tut bis heute weh.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 88
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die Gewaltandrohungen auf Reddit kamen selten. Ein reiner Online-Kontakt schrieb, dass er weiß, wo ich wohne. Ich war völlig verzweifelt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 89
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Snapchat tauchten Deepfake-Videos auf, die mich in kompromittierenden Situationen zeigten. Mein Ex-Partner streitet alles ab.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 90
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Online-Spiele schickte mir mein Ex-Partner [PERSON] konkrete Drohungen, mir körperliche Gewalt anzutun. Ich hatte Todesangst und traute mich kaum noch auf die Straße.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-26')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 91
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine sensiblen Daten wurden auf Snapchat geleakt. Mein Ex-Partner stellte meine Arbeitsstelle und Kontaktdaten online, um mich zu schädigen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 92
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Snapchat schlug mir extremer misogyner Hass entgegen. Eine Person aus meinem persönlichen Umfeld bedrohte mich mit sexistischen Beleidigungen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Frauenhass')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 93
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp verbreitete eine Person aus meinem persönlichen Umfeld Unwahrheiten über mich, was zu einer Welle von Hasskommentaren führte. Ich musste alle meine Accounts deaktivieren.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 94
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf LinkedIn tauchten Deepfake-Videos auf, die mich in kompromittierenden Situationen zeigten. Mein Ex-Partner [PERSON] streitet alles ab.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 95
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf YouTube täuschte mir mein Ex-Partner monatelang Liebe vor, um mich emotional abhängig zu machen und schließlich Geld zu verlangen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-08-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Romance Scam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 96
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Innerhalb weniger Stunden rollte auf Reddit eine Hasswelle gegen mich. Es war unmöglich, mich alleine dagegen zu wehren.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-08-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 97
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die Kommentare auf Discord von einem reinen Online-Kontakt waren absolut entmenschlichend. Mir wurde das Existenzrecht abgesprochen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-08-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 98
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die Gewaltandrohungen auf Snapchat kamen wöchentlich. Mein Ex-Partner [PERSON] schrieb, dass er weiß, wo ich wohne. Ich war völlig verzweifelt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-08-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 99
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde Opfer von Deepfakes auf Xing. Jemand hat mein Gesicht in fremde Videos montiert und verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 100
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Gesicht wurde in Online-Spielen in pornografisches Material hineineditiert. Ein reiner Online-Kontakt hat das Bild in Gruppen geteilt.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-03')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 101
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen gab es immer wieder diskriminierende Angriffe auf meine Person. Eine Person aus meinem persönlichen Umfeld hat mich öffentlich bloßgestellt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Diskriminierung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 102
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich habe Nachrichten auf Discord bekommen, in denen mir mit Prügel und Vernichtung gedroht wurde. Ein reiner Online-Kontakt wusste genau, wie er mir Angst machen kann. Ich habe andere Stellen eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-09-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 103
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X wurden intimste Aufnahmen von mir verbreitet. Mein Ex-Partner [PERSON] wollte mich damit zerstören.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 104
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine sensiblen Daten wurden auf Snapchat geleakt. Mein Ex-Partner stellte meine Arbeitsstelle und Kontaktdaten online, um mich zu schädigen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-09-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 105
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich habe Nachrichten auf Discord bekommen, in denen mir mit Prügel und Vernichtung gedroht wurde. Mein Ex-Partner wusste genau, wie er mir Angst machen kann. Ich habe eine Beratungsstelle eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-09-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 106
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Innerhalb weniger Stunden rollte auf Discord eine Hasswelle gegen mich. Es war unmöglich, mich alleine dagegen zu wehren.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 107
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit Wochen werde ich auf Discord von einem reinen Online-Kontakt belästigt. Er akzeptiert kein Nein und verfolgt jeden meiner Schritte im Netz.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord');

-- Geschichte 108
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Snapchat wurde ich kontinuierlich von meinem Ex-Partner belästigt. Grenzen setzen musste ich ganz allein.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-09-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat');

-- Geschichte 109
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mithilfe von KI hat eine Person aus meinem persönlichen Umfeld gefälschte Nacktbilder von mir erstellt und auf OnlyFans hochgeladen. Ich war schockiert und gedemütigt.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 110
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich habe Nachrichten auf YouTube bekommen, in denen mir mit Prügel und Vernichtung gedroht wurde. Mein Ex-Partner wusste genau, wie er mir Angst machen kann. Ich habe eine Lehrkraft eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 111
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erlebte in Online-Spielen schwere Diskriminierung durch meinen Ex-Partner. Es wurden gezielt Vorurteile geschürt, um mich abzuwerten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Diskriminierung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele');

-- Geschichte 112
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord wurden intimste Aufnahmen von mir verbreitet. Ein reiner Online-Kontakt wollte mich damit zerstören.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 113
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Xing verbreitete eine Person aus meinem persönlichen Umfeld Unwahrheiten über mich, was zu einer Welle von Hasskommentaren führte. Ich musste alle meine Accounts deaktivieren.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 114
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich fiel auf Instagram auf einen Romance Scammer herein. Mein Ex-Partner [PERSON] nutzte mein Vertrauen aus und erpresste mich später.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Romance Scam'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram');

-- Geschichte 115
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit wurden Bilder mit Face-Swap-Technologie von mir verbreitet. Ein reiner Online-Kontakt montierte mein Gesicht auf anzügliche Fotos.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-09-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 116
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Gesicht wurde auf Snapchat in pornografisches Material hineineditiert. Eine unbekannte Person hat das Bild in Gruppen geteilt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-09-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 117
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ein reiner Online-Kontakt nutzte die Standortfunktion von LinkedIn, um mein Bewegungsprofil zu überwachen. Ich musste mein Smartphone komplett zurücksetzen.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 118
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf LinkedIn versuchte eine ältere Person, mein Vertrauen zu gewinnen und intimste Fotos einzufordern. Zum Glück half mir eine Beratungsstelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-09-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 119
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf LinkedIn mit Vergleichen konfrontiert, die mich zutiefst entmenschlichten. Eine unbekannte Person hat jeglichen Respekt vermissen lassen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 120
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich habe mich auf Reddit zu einem Thema geäußert und wurde sofort Ziel von sexistischem Frauenhass durch meinen Ex-Partner.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Frauenhass')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 121
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Online-Spiele wurde mein Standort ohne mein Wissen permanent geortet. Eine unbekannte Person wusste immer, mit wem ich unterwegs war. Ich hatte ständig Angst.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 122
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Spam auf TikTok hörte einfach nicht auf. Mein Ex-Partner schrieb mir in einem einmaligen Vorfall und ließ mir keine ruhige Minute.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok');

-- Geschichte 123
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die Gewaltandrohungen auf YouTube kamen monatlich. Eine Person aus meinem persönlichen Umfeld schrieb, dass er weiß, dass ich in [ORT] wohne. Ich war völlig verzweifelt.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-09-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube');

-- Geschichte 124
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Facebook erlebte ich digitale Gewalt in Form von ständiger Manipulation und Konto-Sperrungen durch eine Person aus meinem persönlichen Umfeld.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 125
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erlebte auf pornografischen Websites schwere Diskriminierung durch meinen Ex-Partner. Es wurden gezielt Vorurteile geschürt, um mich abzuwerten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Diskriminierung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites');

-- Geschichte 126
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord erhielt ich ununterbrochen Kontaktversuche von meinem Ex-Partner. Meine Benachrichtigungen liefen Tag und Nacht heiß.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-09-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 127
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich durfte plötzlich nicht mehr Teil der Community auf Facebook sein. Eine Person aus meinem persönlichen Umfeld hat dafür gesorgt, dass niemand mehr mit mir spricht und alle Inhalte vor mir verborgen werden.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 128
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord wurde ich Opfer von Phishing. Mein Ex-Partner [PERSON] gelangte so an meine Passwörter und privaten Nachrichten.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-09-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 129
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp erlebte ich Angriffe, die meine Würde als Mensch mit Füßen traten. Anvertraut habe ich mich bisher niemandem.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-09-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp');

-- Geschichte 130
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord wurde ich kontinuierlich von meinem Ex-Partner belästigt. Erst mit Hilfe von meinen Freunden konnte ich Grenzen setzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-09-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 131
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine unbekannte Person nutzte die Standortfunktion von WhatsApp, um mein Bewegungsprofil zu überwachen. Ich musste mein Smartphone komplett zurücksetzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-09-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 132
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich durfte plötzlich nicht mehr Teil der Community auf pornografischen Websites sein. Mein Ex-Partner hat dafür gesorgt, dass niemand mehr mit mir spricht und alle Inhalte vor mir verborgen werden.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-09-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 133
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Spam auf YouTube hörte einfach nicht auf. Mein Ex-Partner [PERSON] schrieb mir selten und ließ mir keine ruhige Minute.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 134
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf Facebook öffentlich gedemütigt und wüst beschimpft. Ein reiner Online-Kontakt hat systematisch versucht, meinen Ruf zu zerstören. Schließlich habe ich bei dem Jugendamt Unterstützung gesucht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 135
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die Gewaltandrohungen in Online-Spielen kamen in einem einmaligen Vorfall. Mein Ex-Partner [PERSON] schrieb, dass er weiß, wo ich wohne. Ich war völlig verzweifelt.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 136
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Snapchat wurde mein Standort ohne mein Wissen permanent geortet. Mein Ex-Partner [PERSON] wusste immer, mit wem ich unterwegs war. Ich hatte ständig Angst.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-09-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 137
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf TikTok mit hunderten Nachrichten und Anrufen von einem reinen Online-Kontakt sprichwörtlich zugespamt. Selbst nach Blockieren erstellte er neue Konten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-09-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 138
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Gegen mich wurde auf Xing ein massiver Shitstorm entfacht. Mein Ex-Partner rief hunderte Fremde dazu auf, mich zu attackieren. Mein Posteingang lief über mit Hassnachrichten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-09-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 139
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt auf YouTube eine Phishing-Nachricht von meinem Ex-Partner, woraufhin mein Account gehackt und sensible Daten entwendet wurden.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-09-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 140
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mithilfe von KI hat eine Person aus meinem persönlichen Umfeld gefälschte Nacktbilder von mir erstellt und auf Facebook hochgeladen. Ich war schockiert und gedemütigt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-10-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 141
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit Wochen werde ich auf Snapchat von einer Person aus meinem persönlichen Umfeld belästigt. Er akzeptiert kein Nein und verfolgt jeden meiner Schritte im Netz.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-10-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 142
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde Opfer von Deepfakes auf OnlyFans. Jemand hat mein Gesicht in fremde Videos montiert und verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-10-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 143
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich fiel auf WhatsApp auf einen Romance Scammer herein. Eine Person aus meinem persönlichen Umfeld nutzte mein Vertrauen aus und erpresste mich später.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Romance Scam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 144
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Identitätsmissbrauch auf X führte zu großen finanziellen und seelischen Schäden. Unterstützung holte ich mir bei einer Beratungsstelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 145
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mithilfe von KI hat mein Ex-Partner [PERSON] gefälschte Nacktbilder von mir erstellt und auf Xing hochgeladen. Ich war schockiert und gedemütigt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 146
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf pornografischen Websites wurden intimste Aufnahmen von mir verbreitet. Eine unbekannte Person wollte mich damit zerstören.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-10-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 147
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen erlebte ich digitale Gewalt in Form von ständiger Manipulation und Konto-Sperrungen durch eine Person aus meinem persönlichen Umfeld.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 148
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf OnlyFans mit hunderten Nachrichten und Anrufen von einem reinen Online-Kontakt sprichwörtlich zugespamt. Selbst nach Blockieren erstellte er neue Konten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-10-12')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 149
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine sensiblen Daten wurden auf pornografischen Websites geleakt. Mein Ex-Partner stellte meine Arbeitsstelle und Kontaktdaten online, um mich zu schädigen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 150
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde Opfer von Deepfakes auf pornografischen Websites. Jemand hat mein Gesicht in fremde Videos montiert und verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-10-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 151
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Snapchat wurde ich kontinuierlich von einem reinen Online-Kontakt belästigt. Erst mit Hilfe von dem Jugendamt konnte ich Grenzen setzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-10-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 152
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Online-Spiele fand Cybergrooming statt. Eine Person aus meinem persönlichen Umfeld baute systematisch Kontakt auf, um mich sexuell auszubeuten.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 153
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf TikTok wurden Bilder mit Face-Swap-Technologie von mir verbreitet. Eine Person aus meinem persönlichen Umfeld montierte mein Gesicht auf anzügliche Fotos.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 154
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Eine Person aus meinem persönlichen Umfeld nutzte die Standortfunktion von LinkedIn, um mein Bewegungsprofil zu überwachen. Ich musste mein Smartphone komplett zurücksetzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn');

-- Geschichte 155
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Identitätsmissbrauch auf Facebook führte zu großen finanziellen und seelischen Schäden. Angezeigt habe ich es bisher nicht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook');

-- Geschichte 156
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Rassistische Beleidigungen in Online-Spielen gehören leider zu meinem Alltag, aber der Vorfall mit meinem Ex-Partner war besonders heftig.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Rassismus')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 157
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über WhatsApp wurde mein Standort ohne mein Wissen permanent geortet. Eine Person aus meinem persönlichen Umfeld wusste immer, mit wem ich unterwegs war. Ich hatte ständig Angst.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-10-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 158
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die digitale Belästigung auf Reddit durch eine Person aus meinem persönlichen Umfeld nahm extrem überhand. Ich fühlte mich in meinem eigenen digitalen Raum nicht mehr sicher.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 159
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X erlebte ich Angriffe, die meine Würde als Mensch mit Füßen traten. Ich wandte mich schließlich an eine Lehrkraft.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 160
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord wurde ich von einem reinen Online-Kontakt wiederholt aufs Schärfste beleidigt und herabgewürdigt. Die Nachrichten kamen selten und haben mich psychisch massiv belastet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 161
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich habe Nachrichten auf Reddit bekommen, in denen mir mit Prügel und Vernichtung gedroht wurde. Mein Ex-Partner [PERSON] wusste genau, wie er mir Angst machen kann. Ich habe meine Familie eingeschaltet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-10-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 162
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf LinkedIn trat mein Ex-Partner [PERSON] als meine Person auf und ruinierte meinen Ruf bei Freunden und Kollegen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-10-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 163
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine Identität wurde in Online-Spielen gestohlen. Mein Ex-Partner schloss in meinem Namen Verträge ab und belästigte Kontakte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele');

-- Geschichte 164
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine Identität wurde auf WhatsApp gestohlen. Mein Ex-Partner [PERSON] schloss in meinem Namen Verträge ab und belästigte Kontakte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 165
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit trat eine Person aus meinem persönlichen Umfeld als meine Person auf und ruinierte meinen Ruf bei Freunden und Kollegen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 166
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich habe mich auf LinkedIn zu einem Thema geäußert und wurde sofort Ziel von sexistischem Frauenhass durch eine Person aus meinem persönlichen Umfeld.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-26')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Frauenhass')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 167
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf OnlyFans öffentlich gedemütigt und wüst beschimpft. Mein Ex-Partner hat systematisch versucht, meinen Ruf zu zerstören. Schließlich habe ich bei der Polizei Unterstützung gesucht.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-10-26')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 168
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X wurde eine Hetzkampagne gestartet, um mich aus der Gruppe auszuschließen. Ich fühlte mich komplett einsam und hilflos.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 169
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf OnlyFans tauchte ein Fake-Account von mir auf. Eine Person aus meinem persönlichen Umfeld hat dort meine Fotos hochgeladen und Unwahrheiten verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 170
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf TikTok erlebte ich digitale Gewalt in Form von ständiger Manipulation und Konto-Sperrungen durch meinen Ex-Partner.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-29')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 171
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich durfte plötzlich nicht mehr Teil der Community auf pornografischen Websites sein. Mein Ex-Partner [PERSON] hat dafür gesorgt, dass niemand mehr mit mir spricht und alle Inhalte vor mir verborgen werden.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 172
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf OnlyFans tauchte ein Fake-Account von mir auf. [PERSON] aus meinem persönlichen Umfeld hat dort meine Fotos hochgeladen und Unwahrheiten verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-10-31')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 173
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt auf TikTok eine Phishing-Nachricht von einer Person aus meinem persönlichen Umfeld, woraufhin mein Account gehackt und sensible Daten entwendet wurden.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-10-31')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 174
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erlebte eine Kombination aus verschiedenen digitalen Übergriffen auf Discord durch eine Person aus meinem persönlichen Umfeld, was mich stark belastete.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 175
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf pornografischen Websites veröffentlichte eine Person aus meinem persönlichen Umfeld meine private Wohnadresse und Telefonnummer. Ich bekam danach Drohanrufe von Unbekannten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 176
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine Identität wurde auf WhatsApp gestohlen. Mein Ex-Partner schloss in meinem Namen Verträge ab und belästigte Kontakte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 177
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde Opfer von Deepfakes auf YouTube. Jemand hat mein Gesicht in fremde Videos montiert und verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 178
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord wurden intimste Aufnahmen von mir verbreitet. Mein Ex-Partner wollte mich damit zerstören.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 179
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über LinkedIn wurde mein digitales Leben auf neuartige Weise sabotiert. Eine Person aus meinem persönlichen Umfeld blockierte mir den Zugang zu wichtigen Diensten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 180
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Innerhalb weniger Stunden rollte auf Reddit eine Hasswelle gegen mich. Es war unmöglich, mich alleine dagegen zu wehren.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Shitstorm')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 181
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde Opfer von Deepfakes auf X. Jemand hat mein Gesicht in fremde Videos montiert und verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 182
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp wurde ich von einer Person aus meinem persönlichen Umfeld wiederholt aufs Schärfste beleidigt und herabgewürdigt. Die Nachrichten kamen selten und haben mich psychisch massiv belastet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 183
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ein reiner Online-Kontakt nutzte die Standortfunktion von X, um mein Bewegungsprofil zu überwachen. Ich musste mein Smartphone komplett zurücksetzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)');

-- Geschichte 184
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf YouTube wurde ich Opfer von Phishing. Mein Ex-Partner gelangte so an meine Passwörter und privaten Nachrichten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 185
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Gesicht wurde auf YouTube in pornografisches Material hineineditiert. [PERSON] aus meinem persönlichen Umfeld hat das Bild in Gruppen geteilt.',
    (SELECT id FROM gender WHERE name = 'nicht-binär'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube');

-- Geschichte 186
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Doxxing auf WhatsApp hat mein Leben komplett auf den Kopf gestellt. Mein Ex-Partner [PERSON] hat meine Adresse veröffentlicht, weshalb ich die Polizei um Hilfe bat.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 187
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf pornografischen Websites tauchte ein Fake-Account von mir auf. Mein Ex-Partner hat dort meine Fotos hochgeladen und Unwahrheiten verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-11-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 188
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Xing wurde ich Opfer von Phishing. Mein Ex-Partner [PERSON] gelangte so an meine Passwörter und privaten Nachrichten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 189
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit Wochen werde ich auf Xing von meinem Ex-Partner belästigt. Er akzeptiert kein Nein und verfolgt jeden meiner Schritte im Netz.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 190
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf YouTube gab es immer wieder diskriminierende Angriffe auf meine Person. Eine Person aus meinem persönlichen Umfeld hat mich öffentlich bloßgestellt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-11-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Diskriminierung'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube');

-- Geschichte 191
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde Opfer von Deepfakes auf X. Jemand hat mein Gesicht in fremde Videos montiert und verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 192
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Reddit wurde mein Standort ohne mein Wissen permanent geortet. Ein reiner Online-Kontakt wusste immer, mit wem ich unterwegs war. Ich hatte ständig Angst.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-13')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 193
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen wurde ich Opfer von Phishing. Mein Ex-Partner gelangte so an meine Passwörter und privaten Nachrichten.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-14')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 194
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Der Identitätsmissbrauch auf Xing führte zu großen finanziellen und seelischen Schäden. Unterstützung holte ich mir bei einer Lehrkraft.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 195
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Unter meinem Namen wurde auf LinkedIn ein gefälschtes Profil erstellt. Ein reiner Online-Kontakt nutzte es, um in meinem Namen peinliche Dinge zu schreiben.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-15')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 196
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erlebte eine Kombination aus verschiedenen digitalen Übergriffen auf Instagram durch eine Person aus meinem persönlichen Umfeld, was mich stark belastete.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 197
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Bildbasierte Gewalt auf TikTok hat mir den Boden unter den Füßen weggezogen. Eine Person aus meinem persönlichen Umfeld hat meine intimen Bilder weitergeleitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-16')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Bildbasierte Gewalt')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('TikTok'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 198
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp erlebte ich Angriffe, die meine Würde als Mensch mit Füßen traten. Ich wandte mich schließlich an eine Lehrkraft.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 199
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Xing trat mein Ex-Partner als meine Person auf und ruinierte meinen Ruf bei Freunden und Kollegen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 200
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord versuchte eine ältere Person, mein Vertrauen zu gewinnen und intimste Fotos einzufordern. Zum Glück half mir eine Beratungsstelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-11-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Cybergrooming')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 201
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In unserer Gruppe in Online-Spielen wurde ich gezielt isoliert und aus allen gemeinsamen Chats ausgeschlossen. Mein Ex-Partner [PERSON] hat alle anderen gegen mich aufgehetzt. Das tut bis heute weh.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-17')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 202
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit tauchte ein Fake-Account von mir auf. Mein Ex-Partner [PERSON] hat dort meine Fotos hochgeladen und Unwahrheiten verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 203
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mithilfe von KI hat eine Person aus meinem persönlichen Umfeld gefälschte Nacktbilder von mir erstellt und auf Reddit hochgeladen. Ich war schockiert und gedemütigt.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-19')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 204
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Discord schickte mir eine unbekannte Person konkrete Drohungen, mir körperliche Gewalt anzutun. Ich hatte Todesangst und traute mich kaum noch auf die Straße.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Woche'), (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 205
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In unserer Gruppe auf Reddit wurde ich gezielt isoliert und aus allen gemeinsamen Chats ausgeschlossen. Mein Ex-Partner hat alle anderen gegen mich aufgehetzt. Das tut bis heute weh.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-20')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 206
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich fiel auf pornografischen Websites auf einen Romance Scammer herein. Mein Ex-Partner nutzte mein Vertrauen aus und erpresste mich später.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-21')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Romance Scam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Pornographische Websites'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 207
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mein Gesicht wurde auf Reddit in pornografisches Material hineineditiert. Eine Person aus meinem persönlichen Umfeld hat das Bild in Gruppen geteilt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-22')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 208
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Facebook erlebte ich digitale Gewalt in Form von ständiger Manipulation und Konto-Sperrungen durch eine Person aus meinem persönlichen Umfeld.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-23')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 209
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Als Frau wurde ich auf YouTube systematisch herabgewürdigt und mit frauenfeindlichen Aussagen attackiert. Mein Ex-Partner meinte, Frauen hätten in dem Bereich nichts zu suchen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-11-24')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Frauenhass')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 210
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die Kommentare auf Discord von meinem Ex-Partner waren absolut entmenschlichend. Mir wurde das Existenzrecht abgesprochen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 211
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Es fing harmlos an, aber dann wurde ich auf YouTube täglich beleidigt. Eine Person aus meinem persönlichen Umfeld hat Kommentare unter meinen Beiträgen hinterlassen, die einfach nur verletzend waren.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Beleidigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 212
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine Identität wurde auf Reddit gestohlen. Mein Ex-Partner [PERSON] schloss in meinem Namen Verträge ab und belästigte Kontakte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 213
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit geriet ich in eine Sextortion-Falle. Ein reiner Online-Kontakt verlangte Geld und intime Aufnahmen unter Androhung der Veröffentlichung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '40-49'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-25')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 214
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Reddit geriet ich in eine Sextortion-Falle. Mein Ex-Partner verlangte Geld und intime Aufnahmen unter Androhung der Veröffentlichung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 215
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen erlebte ich Angriffe, die meine Würde als Mensch mit Füßen traten. Ich wandte mich schließlich an eine Lehrkraft.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 216
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Meine Identität wurde auf LinkedIn gestohlen. Eine unbekannte Person schloss in meinem Namen Verträge ab und belästigte Kontakte.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, false, (SELECT id FROM time_since WHERE name = '<1 Monat'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-11-27')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Identitätsmissbrauch')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 217
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Xing wurde ein Gefühlsnetz gesponnen, das mich finanziell und emotional ruinierte.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Unter 14'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-11-28')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Romance Scam'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 218
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf YouTube erlebte ich digitale Gewalt in Form von ständiger Manipulation und Konto-Sperrungen durch eine Person aus meinem persönlichen Umfeld.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-11-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 219
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf Facebook Opfer von digitaler erpresserischer Nötigung mit intimen Fotos. Ich wandte mich schlussendlich an eine Beratungsstelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-11-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 220
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord erlebte ich Angriffe, die meine Würde als Mensch mit Füßen traten. Ich wandte mich schließlich an meine Freunde.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-11-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 221
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich erhielt auf X eine Phishing-Nachricht von meinem Ex-Partner, woraufhin mein Account gehackt und sensible Daten entwendet wurden.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<1 Jahr'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-11-30')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Phishing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 222
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich stellte fest, dass eine Person aus meinem persönlichen Umfeld meinen genauen Standort über eine Spy-App auf OnlyFans verfolgte. Er tauchte plötzlich überall dort auf, wo ich war.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-12-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Only Fans'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 223
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit Wochen werde ich auf Snapchat von einer unbekannten Person belästigt. Er akzeptiert kein Nein und verfolgt jeden meiner Schritte im Netz.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = 'Ab 50'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 224
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Xing erlebte ich Angriffe, die meine Würde als Mensch mit Füßen traten. Ich wandte mich schließlich an meine Familie.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-01')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 225
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über Discord schickte mir mein Ex-Partner [PERSON] konkrete Drohungen, mir körperliche Gewalt anzutun. Ich hatte Todesangst und traute mich kaum noch auf die Straße.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-12-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 226
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Durch Face-Swap in Online-Spielen wurde mein Aussehen missbraucht, um mich vor Bekannten bloßzustellen.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-12-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 227
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen erlebte ich digitale Gewalt in Form von ständiger Manipulation und Konto-Sperrungen durch eine unbekannte Person.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-02')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sonstige')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 228
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Facebook erlebte ich Angriffe, die meine Würde als Mensch mit Füßen traten. Ich wandte mich schließlich an meine Familie.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-03')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Entmenschlichung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 229
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die digitale Belästigung auf LinkedIn durch einen reinen Online-Kontakt nahm extrem überhand. Ich fühlte mich in meinem eigenen digitalen Raum nicht mehr sicher.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-12-03')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 230
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit Wochen werde ich auf Snapchat von meinem Ex-Partner belästigt. Er akzeptiert kein Nein und verfolgt jeden meiner Schritte im Netz.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-12-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Familie', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 231
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Durch Face-Swap auf LinkedIn wurde mein Aussehen missbraucht, um mich vor Bekannten bloßzustellen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-12-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 232
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich wurde auf Facebook Opfer von digitaler erpresserischer Nötigung mit intimen Fotos. Ich wandte mich schlussendlich an eine Beratungsstelle.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-12-04')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 233
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf LinkedIn tauchte ein Fake-Account von mir auf. Eine unbekannte Person hat dort meine Fotos hochgeladen und Unwahrheiten verbreitet.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 234
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Über WhatsApp wurde ich von meinem Ex-Partner erpresst: Wenn ich keine weiteren intimen Bilder schicke, werden bestehende Fotos veröffentlicht.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-12-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 235
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf WhatsApp veröffentlichte mein Ex-Partner [PERSON] meine private Wohnadresse und Telefonnummer. Ich bekam danach Drohanrufe von Unbekannten.',
    (SELECT id FROM gender WHERE name = 'andere'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-12-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Doxxing')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('WhatsApp'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 236
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf LinkedIn tauchten Deepfake-Videos auf, die mich in kompromittierenden Situationen zeigten. [PERSON] aus meinem persönlichen Umfeld streitet alles ab.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-05')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 237
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('In Online-Spielen wurde ich kontinuierlich von einer Person aus meinem persönlichen Umfeld belästigt. Erst mit Hilfe von meinen Freunden konnte ich Grenzen setzen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 238
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Unter meinem Namen wurde auf YouTube ein gefälschtes Profil erstellt. Ein reiner Online-Kontakt nutzte es, um in meinem Namen peinliche Dinge zu schreiben.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Fake-Profil')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('YouTube'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 239
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Seit Wochen werde ich auf Instagram von einer unbekannten Person belästigt. Er akzeptiert kein Nein und verfolgt jeden meiner Schritte im Netz.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person/en ist/sind für mich fremd.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-12-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 240
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich stellte fest, dass mein Ex-Partner [PERSON] meinen genauen Standort über eine Spy-App auf Snapchat verfolgte. Er tauchte plötzlich überall dort auf, wo ich war.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'einmaliges Erlebnis'), 'published', '2026-12-06')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ortung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 241
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Durch Face-Swap in Online-Spielen wurde mein Aussehen missbraucht, um mich vor Bekannten bloßzustellen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Face-Swap')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Online Spiele'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 242
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Ich durfte plötzlich nicht mehr Teil der Community auf Reddit sein. Mein Ex-Partner hat dafür gesorgt, dass niemand mehr mit mir spricht und alle Inhalte vor mir verborgen werden.',
    (SELECT id FROM gender WHERE name = 'divers'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-07')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Reddit'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Jugendamt', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 243
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Als Frau wurde ich auf Facebook systematisch herabgewürdigt und mit frauenfeindlichen Aussagen attackiert. Eine Person aus meinem persönlichen Umfeld meinte, Frauen hätten in dem Bereich nichts zu suchen.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<6 Monate'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Frauenhass'))
INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Facebook');

-- Geschichte 244
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die Gewaltandrohungen auf Snapchat kamen monatlich. Ein reiner Online-Kontakt schrieb, dass er weiß, wo ich wohne. Ich war völlig verzweifelt.',
    (SELECT id FROM gender WHERE name = 'männlich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Gewaltandrohung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 245
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Die digitale Belästigung auf Instagram durch meinen Ex-Partner nahm extrem überhand. Ich fühlte mich in meinem eigenen digitalen Raum nicht mehr sicher.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-08')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Belästigung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Instagram'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Lehrer*innen/Dozent*innen/Betreuer*innen/Sozialarbeiter*innen', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 246
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord wurde eine Hetzkampagne gestartet, um mich aus der Gruppe auszuschließen. Ich fühlte mich komplett einsam und hilflos.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    true, false, (SELECT id FROM time_since WHERE name = '<2 Jahre'), (SELECT id FROM frequency WHERE name = 'mehrmals pro Monat'), 'published', '2026-12-09')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Ausgrenzung')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Freund*innen', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 247
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Mithilfe von KI hat mein Ex-Partner gefälschte Nacktbilder von mir erstellt und auf LinkedIn hochgeladen. Ich war schockiert und gedemütigt.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    false, true, NULL, (SELECT id FROM frequency WHERE name = 'mehrmals pro Woche'), 'published', '2026-12-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Deepfakes')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('LinkedIn'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 248
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf X erhielt ich ununterbrochen Kontaktversuche von meinem Ex-Partner. Meine Benachrichtigungen liefen Tag und Nacht heiß.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '18-29'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Die Person ist mein*e (Ex-)Partner*in'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'täglich'), 'published', '2026-12-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Spam')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('X (ehem. Twitter)'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Andere', 'hat geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 249
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Auf Discord geriet ich in eine Sextortion-Falle. [PERSON] aus meinem persönlichen Umfeld verlangte Geld und intime Aufnahmen unter Androhung der Veröffentlichung.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '14-17'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich bin der/den Person/en schon einmal persönlich begegnet.'),
    false, false, (SELECT id FROM time_since WHERE name = '>2 Jahre'), (SELECT id FROM frequency WHERE name = 'etwa 1x/Woche'), 'published', '2026-12-10')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Sextortion')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Discord'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Hilfsorganisation', 'hat nicht geholfen')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

-- Geschichte 250
WITH s AS (
  INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id, only_digital, ongoing, time_since_id, frequency_id, status, created_on)
  VALUES ('Rassistische Beleidigungen auf Snapchat gehören leider zu meinem Alltag, aber der Vorfall mit einem reinen Online-Kontakt war besonders heftig.',
    (SELECT id FROM gender WHERE name = 'weiblich'), (SELECT id FROM age_group WHERE name = '30-39'),
    (SELECT id FROM perpetrator_relation WHERE name = 'Ich kenne die Person/en gut aus dem digitalen Raum.'),
    true, true, NULL, (SELECT id FROM frequency WHERE name = 'seltener'), 'published', '2026-12-11')
  RETURNING id),
l0 AS (
  INSERT INTO story_category (story_id, category_id, suggested)
  SELECT s.id, c.id, false FROM s, category c WHERE c.name IN ('Rassismus')),
l1 AS (
  INSERT INTO story_platform (story_id, platform_id)
  SELECT s.id, p.id FROM s, platform p WHERE p.name IN ('Snapchat'))
INSERT INTO story_help_source (story_id, help_source_id, help_rating_id)
  SELECT s.id, h.id, r.id FROM s, (VALUES ('Polizei', 'hat es noch schlimmer gemacht')) v(src, rating)
  JOIN help_source h ON h.name = v.src JOIN help_rating r ON r.name = v.rating;

COMMIT;
