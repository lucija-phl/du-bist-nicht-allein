# Endpunkte rund um Geschichten: Pruefen (POST /stories/check), automatisch anonymisieren
# (POST /stories/anonymize), Speichern (POST /stories), Loeschen per Code (POST /stories/delete),
# Lesen (GET /stories, GET /stories/cloud fuer die Wolke, GET /stories/{id}).
# WICHTIG Datenschutz: Texte und Loesch-Codes werden hier nie geloggt.
from fastapi import APIRouter, Depends, HTTPException, Query
from psycopg2 import errors
from psycopg2.extensions import connection, cursor

from app.db import get_conn
from app.models import (
    AnonymizeRequest, AnonymizeResponse, CheckRequest, CheckResponse, CheckWarning, CloudPoint,
    DeleteRequest, DeleteResponse, FindingOut, HelpAnswerOut, StoryCreate, StoryCreated,
    StoryDetail, StoryList, StorySummary, SuggestedCategory,
)
from app.routers.options import help_offers_for
from app.services import anonymize, delete_code
from app.services.categorize import suggest_categories
from app.services.category_match import find_existing
from app.services.story_filters import PUBLIC_MAIN_ID, StoryFilters

router = APIRouter(prefix="/stories", tags=["stories"])

MIN_TEXT_LENGTH = 20  # wie in der DB (story.text)

# Hinweistexte pro Fundtyp. Bewusst ohne Umlaute formuliert; das Frontend kann
# anhand des Codes auch eigene Texte anzeigen.
WARNINGS_BY_TYPE = {
    "EMAIL": ("contains_email",
              "In deinem Text steht eine Mailadresse. Sie wird beim Speichern automatisch durch [EMAIL] ersetzt."),
    "TELEFON": ("contains_phone",
                "In deinem Text steht eine Telefonnummer. Sie wird beim Speichern automatisch durch [TELEFON] ersetzt."),
    "PERSON": ("contains_person",
               "In deinem Text steht vermutlich ein Name. Damit niemand erkannt werden kann, "
               "kannst du ihn selbst aendern oder automatisch durch [PERSON] ersetzen lassen."),
    "ORT": ("contains_location",
            "In deinem Text steht vermutlich ein Ort. Ein genauer Ort kann verraten, wer du bist. "
            "Du kannst ihn selbst aendern oder automatisch durch [ORT] ersetzen lassen."),
    "ORGANISATION": ("contains_organisation",
                     "In deinem Text steht vermutlich eine Organisation, z. B. eine Schule oder ein Arbeitgeber. "
                     "Du kannst sie selbst aendern oder automatisch durch [ORGANISATION] ersetzen lassen."),
    "URL": ("contains_link",
            "In deinem Text steht ein Link. Ein Link kann auf dich oder andere Personen hinweisen."),
    "HANDLE": ("contains_handle",
               "In deinem Text steht ein Benutzername (@...). Er kann auf dich oder andere Personen hinweisen."),
}


def _known_terms(conn: connection) -> set[str]:
    """Plattformen, Kategorienamen und Keywords (kleingeschrieben): sollen keinen
    Anonymisierungs-Hinweis ausloesen ("Instagram", "Cybermobbing", "Doxxing")."""
    with conn.cursor() as cur:
        cur.execute(
            "SELECT lower(name) FROM platform "
            "UNION SELECT lower(name) FROM category "
            "UNION SELECT lower(word) FROM keyword"
        )
        return {row[0] for row in cur.fetchall()}


def _findings_out(field: str, findings: list[anonymize.Finding]) -> list[FindingOut]:
    """Interne Funde in das Antwort-Format umwandeln."""
    return [
        FindingOut(field=field, type=f.type, text=f.text, start=f.start, end=f.end,
                   suggestion=f.suggestion, auto_masked=f.type in anonymize.HARD_PII_TYPES)
        for f in findings
    ]


@router.post("/check", response_model=CheckResponse)
def check_story(req: CheckRequest, conn: connection = Depends(get_conn, scope="function")):
    """Prueft eine Geschichte VOR dem Veroeffentlichen. Speichert nichts.

    Liefert Fundstellen (zum Markieren), Hinweise und Kategorie-Vorschlaege.
    Ohne text (nur custom_category) wird nur der Name der eigenen Kategorie geprueft.
    """
    ignore = _known_terms(conn)

    # 1) Fundstellen im Text und ggf. in der eigenen Kategorie suchen
    findings: list[FindingOut] = []
    fields = {"text": req.text or "", "custom_category": req.custom_category or ""}
    for field, value in fields.items():
        findings += _findings_out(field, anonymize.find_pii(value, ignore))

    # 2) Hinweise formulieren: pro Typ nur EINEN Hinweis (nicht bei 3 Namen dreimal)
    warnings: list[CheckWarning] = []
    if req.text is not None and len(req.text.strip()) < MIN_TEXT_LENGTH:
        warnings.append(CheckWarning(
            code="too_short",
            message=f"Deine Geschichte ist noch sehr kurz. Sie braucht mindestens {MIN_TEXT_LENGTH} Zeichen.",
        ))
    for typ in dict.fromkeys(f.type for f in findings if f.field == "text"):  # Reihenfolge behalten
        code, message = WARNINGS_BY_TYPE[typ]
        warnings.append(CheckWarning(code=code, message=message))
    if any(f.field == "custom_category" for f in findings):
        warnings.append(CheckWarning(
            code="custom_category_pii",
            message="In deiner eigenen Kategorie steht etwas, das auf eine Person hinweisen kann.",
        ))
    if not anonymize.model_loaded():
        warnings.append(CheckWarning(
            code="ner_unavailable",
            message="Namen und Orte wurden gerade nicht automatisch erkannt. "
                    "Bitte lies deinen Text selbst noch einmal durch.",
        ))

    # 3) Kategorie-Vorschlaege per Volltextsuche (nur wenn ein Text geschickt wurde)
    suggestions: list[SuggestedCategory] = []
    if req.text:
        with conn.cursor() as cur:
            suggestions = [SuggestedCategory(**vars(s)) for s in suggest_categories(cur, req.text)]

    return CheckResponse(
        findings=findings,
        warnings=warnings,
        suggested_categories=suggestions,
        ner_available=anonymize.model_loaded(),
    )


@router.post("/anonymize", response_model=AnonymizeResponse)
def anonymize_story(req: AnonymizeRequest, conn: connection = Depends(get_conn, scope="function")):
    """Automatisch anonymisieren, wenn die Person ihren Text nicht selbst aendern will.

    Die Funde werden hier NEU gesucht (nicht vom Frontend uebernommen). Ersetzt werden alle
    ausser denen in keep (Fehlalarme, die die Person abgewaehlt hat). Speichert nichts.
    """
    keep = {k.strip().lower() for k in req.keep}  # Vergleich ohne Gross-/Kleinschreibung
    findings = anonymize.find_pii(req.text, _known_terms(conn))
    to_replace = [f for f in findings if f.text.strip().lower() not in keep]
    return AnonymizeResponse(
        text=anonymize.mask_findings(req.text, to_replace),
        replaced=_findings_out("text", to_replace),
        ner_available=anonymize.model_loaded(),
    )


# ---------------------------------------------------------------------------
# Speichern
# ---------------------------------------------------------------------------
def _get_or_create_category(cur: cursor, name: str, parent_id: int | None) -> int:
    """Eigene Kategorie: vorhandene nutzen, sonst neu anlegen.

    "Vorhanden" auch bei anderer Schreibweise oder einem Tippfehler ("doxing" -> "Doxxing"),
    siehe category_match. Neue Kategorien sind nicht freigegeben (approved = false) und haengen
    unter der gewaehlten Hauptkategorie (parent_id) oder sind eine neue Hauptkategorie (None).
    """
    cur.execute("SELECT id, name, approved FROM category")
    existing = find_existing(cur.fetchall(), name)
    if existing is not None:
        return existing
    if parent_id is not None:
        cur.execute("SELECT 1 FROM category WHERE id = %s AND approved AND parent_id IS NULL",
                    (parent_id,))
        if cur.fetchone() is None:
            raise HTTPException(status_code=422,
                                detail="Die gewaehlte Hauptkategorie gibt es nicht.")
    # ON CONFLICT greift auch beim Index auf lower(name) -> keine Dublette
    cur.execute(
        "INSERT INTO category (name, parent_id, user_created, approved) "
        "VALUES (%s, %s, true, false) ON CONFLICT DO NOTHING",
        (name, parent_id),
    )
    cur.execute("SELECT id FROM category WHERE lower(name) = lower(%s)", (name,))
    return cur.fetchone()[0]


def _check_selectable(cur: cursor, category_ids: list[int]) -> None:
    """Waehlbar sind alle freigegebenen Kategorien: Haupt- und Unterkategorien, auch beides
    zusammen (z. B. "Cybermobbing" und "Beleidigung"). Eigene, nicht freigegebene nur per
    custom_category -> sonst 422.
    """
    if not category_ids:
        return
    cur.execute("SELECT count(*) FROM category WHERE id = ANY(%s) AND approved", (category_ids,))
    if cur.fetchone()[0] != len(set(category_ids)):
        raise HTTPException(status_code=422, detail="Eine der gewaehlten Kategorien gibt es nicht.")


def _link(cur: cursor, table: str, column: str, story_id: int, ids: list[int]) -> None:
    """Verknuepft die Geschichte mit mehreren Eintraegen (z. B. Plattformen).

    table/column kommen nur aus unserem Code (nie von Nutzer*innen), die IDs als Parameter.
    """
    for item_id in ids:
        cur.execute(f"INSERT INTO {table} (story_id, {column}) VALUES (%s, %s)", (story_id, item_id))


@router.post("", response_model=StoryCreated, status_code=201)
def create_story(story: StoryCreate, conn: connection = Depends(get_conn, scope="function")):
    """Speichert eine Geschichte (alles in EINER Transaktion, siehe get_conn).

    Sicherheitsnetz: Mailadressen und Telefonnummern werden automatisch ersetzt.
    Antwortet mit einem Loesch-Code, den nur die Person kennt (in der DB steht nur der Hash).
    """
    # 1) Sicherheitsnetz auf Text und eigene Kategorie anwenden
    text = anonymize.mask_hard_pii(story.text)
    custom = anonymize.mask_hard_pii(story.custom_category) if story.custom_category else None
    code = delete_code.generate()

    try:
        with conn.cursor() as cur:
            # 2) Auswahl pruefen, eigene Kategorie finden oder anlegen
            _check_selectable(cur, story.category_ids)
            category_ids = list(story.category_ids)
            if custom:
                custom_id = _get_or_create_category(cur, custom, story.custom_category_parent_id)
                if custom_id not in category_ids:
                    category_ids.append(custom_id)

            # 3) Geschichte speichern
            cur.execute(
                """
                INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id,
                                   only_digital, ongoing, time_since_id, frequency_id,
                                   delete_code_hash)
                VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING id
                """,
                (text, story.gender_id, story.age_group_id, story.perpetrator_relation_id,
                 story.only_digital, story.ongoing, story.time_since_id, story.frequency_id,
                 delete_code.hash_code(code)),
            )
            story_id = cur.fetchone()[0]

            # 4) Kategorien verknuepfen. "suggested" bestimmt das Backend selbst per
            #    Volltextsuche, damit die Auswertung der Keywords verlaesslich bleibt.
            suggested_ids = {s.id for s in suggest_categories(cur, text)}
            for cid in category_ids:
                cur.execute(
                    "INSERT INTO story_category (story_id, category_id, suggested) VALUES (%s, %s, %s)",
                    (story_id, cid, cid in suggested_ids),
                )
            # Hilfe-Tabelle: pro Stelle eine Bewertung
            for h in story.help:
                cur.execute(
                    "INSERT INTO story_help_source (story_id, help_source_id, help_rating_id) "
                    "VALUES (%s, %s, %s)",
                    (story_id, h.help_source_id, h.help_rating_id),
                )
            _link(cur, "story_platform", "platform_id", story_id, story.platform_ids)

            # 5) oeffentliche Kategorie-Namen (nicht freigegebene -> "Sonstige")
            cur.execute(f"SELECT {CATEGORIES_SQL}, {SUBCATEGORIES_SQL} FROM story s WHERE s.id = %s",
                        (story_id,))
            main_names, sub_names = cur.fetchone()

            # 6) Hilfsangebote; passt keins (z. B. nur eigene Kategorie), dann alle zeigen,
            #    damit jede Person nach dem Teilen Hilfe angezeigt bekommt
            offers = help_offers_for(cur, category_ids, fallback_all=True)
    except errors.ForeignKeyViolation:
        # z. B. gender_id = 999: die DB lehnt unbekannte IDs ab -> verstaendliche Antwort statt 500
        raise HTTPException(status_code=422, detail="Eine der gewaehlten Antworten gibt es nicht.")
    except errors.CheckViolation:
        # Randfall: durch das Ersetzen (z. B. "a@b.de" -> "[EMAIL]") wird der Text zu lang
        raise HTTPException(status_code=422, detail="Der Text ist nach dem Anonymisieren zu lang.")

    return StoryCreated(
        id=story_id, text=text, masked=text != story.text,
        categories=main_names, subcategories=sub_names, help_offers=offers, delete_code=code,
    )


@router.post("/delete", response_model=DeleteResponse)
def delete_story(req: DeleteRequest, conn: connection = Depends(get_conn, scope="function")):
    """Loescht eine Geschichte endgueltig mit dem Loesch-Code (inkl. aller Verknuepfungen).

    Gesucht wird ueber den Hash; der Code selbst wird nie gespeichert oder geloggt.
    """
    with conn.cursor() as cur:
        # Eigene (nicht freigegebene) Kategorien der Geschichte merken, BEVOR die
        # Verknuepfungen per CASCADE verschwinden
        cur.execute(
            "SELECT sc.category_id FROM story s "
            "JOIN story_category sc ON sc.story_id = s.id "
            "JOIN category c ON c.id = sc.category_id "
            "WHERE s.delete_code_hash = %s AND NOT c.approved",
            (delete_code.hash_code(req.delete_code),),
        )
        own_category_ids = [r[0] for r in cur.fetchall()]

        # ON DELETE CASCADE entfernt Kategorien-, Plattform- und Hilfe-Verknuepfungen mit
        cur.execute("DELETE FROM story WHERE delete_code_hash = %s RETURNING id",
                    (delete_code.hash_code(req.delete_code),))
        if cur.fetchone() is None:
            raise HTTPException(status_code=404, detail="Zu diesem Loesch-Code gibt es keine Geschichte.")

        # Eigene Kategorien mitloeschen, wenn keine andere Geschichte sie nutzt.
        # Grund: darin kann z. B. ein Name stehen, der sonst nach dem Loeschen bliebe.
        # Freigegebene Kategorien bleiben immer.
        if own_category_ids:
            cur.execute(
                "DELETE FROM category c WHERE c.id = ANY(%s) AND NOT c.approved "
                "AND NOT EXISTS (SELECT 1 FROM story_category sc WHERE sc.category_id = c.id)",
                (own_category_ids,),
            )
    return DeleteResponse(deleted=True)


# ---------------------------------------------------------------------------
# Lesen
# ---------------------------------------------------------------------------
PREVIEW_LENGTH = 200  # Zeichen fuer die Vorschau in der Liste

# Teilabfragen fuer die Namen einer Geschichte (s = story). Von Speichern, Liste und Detail genutzt.
# Hauptkategorien (eigene, nicht freigegebene -> "Sonstige"), Reihenfolge wie in seed.sql
CATEGORIES_SQL = f"""ARRAY(
    SELECT m.name FROM category m
    WHERE m.id IN (SELECT {PUBLIC_MAIN_ID}
                   FROM story_category sc JOIN category c ON c.id = sc.category_id
                   WHERE sc.story_id = s.id)
    ORDER BY m.id)"""
# Unterkategorien; eigene (nicht freigegebene) erscheinen nicht, nur ihre Hauptkategorie "Sonstige"
SUBCATEGORIES_SQL = """ARRAY(
    SELECT c.name FROM story_category sc JOIN category c ON c.id = sc.category_id
    WHERE sc.story_id = s.id AND c.approved AND c.parent_id IS NOT NULL
    ORDER BY c.id)"""
PLATFORMS_SQL = """ARRAY(
    SELECT p.name FROM story_platform sp JOIN platform p ON p.id = sp.platform_id
    WHERE sp.story_id = s.id ORDER BY p.name)"""
# Hilfe-Tabelle als JSON-Liste [{"source": ..., "rating": ...}], Reihenfolge wie im Formular
HELP_SQL = """COALESCE((
    SELECT json_agg(json_build_object('source', h.name, 'rating', r.name) ORDER BY h.id)
    FROM story_help_source sh
    JOIN help_source h ON h.id = sh.help_source_id
    JOIN help_rating r ON r.id = sh.help_rating_id
    WHERE sh.story_id = s.id), '[]'::json)"""


def _preview(text: str) -> str:
    """Anfang des Textes, an einer Wortgrenze abgeschnitten."""
    if len(text) <= PREVIEW_LENGTH:
        return text
    cut = text[:PREVIEW_LENGTH].rsplit(" ", 1)[0]  # nicht mitten im Wort abschneiden
    return cut.rstrip(" ,.;:") + " …"


@router.get("", response_model=StoryList)
def list_stories(
    filters: StoryFilters = Depends(),
    limit: int = Query(default=20, ge=1, le=100),  # max. 100 pro Seite
    offset: int = Query(default=0, ge=0),
    conn: connection = Depends(get_conn, scope="function"),
):
    """Liste veroeffentlichter Geschichten mit Filtern und Seiten, neueste zuerst."""
    where, params = filters.where()

    with conn.cursor() as cur:
        cur.execute(f"SELECT count(*) FROM story s WHERE {where}", params)
        total = cur.fetchone()[0]

        cur.execute(
            f"""
            SELECT s.id, s.text, s.created_on, {CATEGORIES_SQL}, {SUBCATEGORIES_SQL}, {PLATFORMS_SQL}
            FROM story s
            WHERE {where}
            ORDER BY s.created_on DESC, s.id DESC
            LIMIT %s OFFSET %s
            """,
            params + [limit, offset],
        )
        items = [
            StorySummary(id=r[0], preview=_preview(r[1]), created_on=r[2],
                         categories=r[3], subcategories=r[4], platforms=r[5])
            for r in cur.fetchall()
        ]
    return StoryList(items=items, total=total, limit=limit, offset=offset)


# Muss VOR "/{story_id}" stehen, sonst wuerde "cloud" als id gelesen (-> 422)
@router.get("/cloud", response_model=list[CloudPoint])
def cloud_points(
    filters: StoryFilters = Depends(),
    conn: connection = Depends(get_conn, scope="function"),
):
    """Alle Punkte fuer die Wolke in EINER Antwort: nur id, Kategorien und Datum, kein Text.

    Die Wolke gruppiert nach Hauptkategorie (categories).

    Klein genug fuer alle Geschichten auf einmal; den Text laedt das Frontend erst beim Klick.
    """
    where, params = filters.where()
    with conn.cursor() as cur:
        cur.execute(
            f"""
            SELECT s.id, {CATEGORIES_SQL}, {SUBCATEGORIES_SQL}, s.created_on
            FROM story s
            WHERE {where}
            ORDER BY s.created_on DESC, s.id DESC
            """,
            params,
        )
        return [CloudPoint(id=r[0], categories=r[1], subcategories=r[2], created_on=r[3])
                for r in cur.fetchall()]


@router.get("/{story_id}", response_model=StoryDetail)
def get_story(story_id: int, conn: connection = Depends(get_conn, scope="function")):
    """Eine vollstaendige Geschichte mit allen Angaben (404, wenn es sie nicht gibt)."""
    with conn.cursor() as cur:
        # LEFT JOIN: Geschichten ohne z. B. Altersangabe trotzdem finden
        cur.execute(
            f"""
            SELECT s.id, s.text, s.created_on, g.name, a.name, r.name, s.only_digital,
                   s.ongoing, t.name, fr.name,
                   {CATEGORIES_SQL}, {SUBCATEGORIES_SQL}, {PLATFORMS_SQL}, {HELP_SQL}
            FROM story s
            LEFT JOIN gender g               ON g.id = s.gender_id
            LEFT JOIN age_group a            ON a.id = s.age_group_id
            LEFT JOIN perpetrator_relation r ON r.id = s.perpetrator_relation_id
            LEFT JOIN time_since t           ON t.id = s.time_since_id
            LEFT JOIN frequency fr           ON fr.id = s.frequency_id
            WHERE s.id = %s AND s.status = 'published'
            """,
            (story_id,),
        )
        row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Diese Geschichte gibt es nicht.")
    return StoryDetail(
        id=row[0], text=row[1], created_on=row[2], gender=row[3], age_group=row[4],
        perpetrator_relation=row[5], only_digital=row[6], ongoing=row[7],
        time_since=row[8], frequency=row[9], categories=row[10], subcategories=row[11],
        platforms=row[12], help=[HelpAnswerOut(**h) for h in row[13]],
    )
