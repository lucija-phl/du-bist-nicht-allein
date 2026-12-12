# Endpunkte rund um Geschichten: Pruefen (POST /stories/check) und Speichern (POST /stories).
# WICHTIG Datenschutz: Texte werden hier nie geloggt.
from fastapi import APIRouter, Depends, HTTPException
from psycopg2 import errors
from psycopg2.extensions import connection, cursor

from app.db import get_conn
from app.models import (
    CheckRequest, CheckResponse, CheckWarning, FindingOut, StoryCreate, StoryCreated,
    SuggestedCategory,
)
from app.routers.options import help_offers_for
from app.services import anonymize
from app.services.categorize import suggest_categories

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
               "In deinem Text steht vermutlich ein Name. Bitte ersetze ihn, z. B. durch [PERSON], "
               "damit niemand erkannt werden kann."),
    "ORT": ("contains_location",
            "In deinem Text steht vermutlich ein Ort. Ein genauer Ort kann verraten, wer du bist."),
    "ORGANISATION": ("contains_organisation",
                     "In deinem Text steht vermutlich eine Organisation, z. B. eine Schule oder ein Arbeitgeber. "
                     "Sie kann Hinweise auf dich geben."),
    "URL": ("contains_link",
            "In deinem Text steht ein Link. Ein Link kann auf dich oder andere Personen hinweisen."),
    "HANDLE": ("contains_handle",
               "In deinem Text steht ein Benutzername (@...). Er kann auf dich oder andere Personen hinweisen."),
}


def _platform_names(conn: connection) -> set[str]:
    """Plattformnamen (kleingeschrieben): sollen keinen Anonymisierungs-Hinweis ausloesen."""
    with conn.cursor() as cur:
        cur.execute("SELECT lower(name) FROM platform")
        return {row[0] for row in cur.fetchall()}


@router.post("/check", response_model=CheckResponse)
def check_story(req: CheckRequest, conn: connection = Depends(get_conn)):
    """Prueft eine Geschichte VOR dem Veroeffentlichen. Speichert nichts.

    Liefert Fundstellen (zum Markieren), Hinweise und Kategorie-Vorschlaege.
    """
    ignore = _platform_names(conn)

    # 1) Fundstellen im Text und ggf. in der eigenen Kategorie suchen
    findings: list[FindingOut] = []
    fields = {"text": req.text, "custom_category": req.custom_category or ""}
    for field, value in fields.items():
        for f in anonymize.find_pii(value, ignore):
            findings.append(FindingOut(
                field=field, type=f.type, text=f.text, start=f.start, end=f.end,
                suggestion=f.suggestion, auto_masked=f.type in anonymize.HARD_PII_TYPES,
            ))

    # 2) Hinweise formulieren: pro Typ nur EINEN Hinweis (nicht bei 3 Namen dreimal)
    warnings: list[CheckWarning] = []
    if len(req.text.strip()) < MIN_TEXT_LENGTH:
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

    # 3) Kategorie-Vorschlaege per Volltextsuche
    with conn.cursor() as cur:
        suggestions = [SuggestedCategory(**vars(s)) for s in suggest_categories(cur, req.text)]

    return CheckResponse(
        findings=findings,
        warnings=warnings,
        suggested_categories=suggestions,
        ner_available=anonymize.model_loaded(),
    )


# ---------------------------------------------------------------------------
# Speichern
# ---------------------------------------------------------------------------
def _get_or_create_category(cur: cursor, name: str) -> int:
    """Eigene Kategorie: vorhandene nutzen (Gross-/Kleinschreibung egal), sonst neu anlegen.

    Neue Kategorien sind nicht freigegeben (approved = false) -> oeffentlich als "Sonstige".
    """
    # ON CONFLICT greift auch beim Index auf lower(name) -> keine Dublette
    cur.execute(
        "INSERT INTO category (name, user_created, approved) VALUES (%s, true, false) "
        "ON CONFLICT DO NOTHING",
        (name,),
    )
    cur.execute("SELECT id FROM category WHERE lower(name) = lower(%s)", (name,))
    return cur.fetchone()[0]


def _link(cur: cursor, table: str, column: str, story_id: int, ids: list[int]) -> None:
    """Verknuepft die Geschichte mit mehreren Eintraegen (z. B. Plattformen).

    table/column kommen nur aus unserem Code (nie von Nutzer*innen), die IDs als Parameter.
    """
    for item_id in ids:
        cur.execute(f"INSERT INTO {table} (story_id, {column}) VALUES (%s, %s)", (story_id, item_id))


@router.post("", response_model=StoryCreated, status_code=201)
def create_story(story: StoryCreate, conn: connection = Depends(get_conn)):
    """Speichert eine Geschichte (alles in EINER Transaktion, siehe get_conn).

    Sicherheitsnetz: Mailadressen und Telefonnummern werden automatisch ersetzt.
    """
    # 1) Sicherheitsnetz auf Text und eigene Kategorie anwenden
    text = anonymize.mask_hard_pii(story.text)
    custom = anonymize.mask_hard_pii(story.custom_category) if story.custom_category else None

    try:
        with conn.cursor() as cur:
            # 2) eigene Kategorie finden oder anlegen
            category_ids = list(story.category_ids)
            if custom:
                custom_id = _get_or_create_category(cur, custom)
                if custom_id not in category_ids:
                    category_ids.append(custom_id)

            # 3) Geschichte speichern
            cur.execute(
                """
                INSERT INTO story (text, gender_id, age_group_id, perpetrator_relation_id,
                                   only_digital, time_since_id)
                VALUES (%s, %s, %s, %s, %s, %s)
                RETURNING id
                """,
                (text, story.gender_id, story.age_group_id, story.perpetrator_relation_id,
                 story.only_digital, story.time_since_id),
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
            _link(cur, "story_help_source", "help_source_id", story_id, story.help_source_ids)
            _link(cur, "story_platform", "platform_id", story_id, story.platform_ids)

            # 5) oeffentliche Kategorie-Namen (nicht freigegebene -> "Sonstige")
            cur.execute(
                "SELECT DISTINCT CASE WHEN approved THEN name ELSE 'Sonstige' END "
                "FROM category WHERE id = ANY(%s) ORDER BY 1",
                (category_ids,),
            )
            public_names = [r[0] for r in cur.fetchall()]

            # 6) Hilfsangebote; passt keins (z. B. nur eigene Kategorie), dann alle zeigen,
            #    damit jede Person nach dem Teilen Hilfe angezeigt bekommt
            offers = help_offers_for(cur, category_ids) if category_ids else []
            if not offers:
                offers = help_offers_for(cur, None)
    except errors.ForeignKeyViolation:
        # z. B. gender_id = 999: die DB lehnt unbekannte IDs ab -> verstaendliche Antwort statt 500
        raise HTTPException(status_code=422, detail="Eine der gewaehlten Antworten gibt es nicht.")
    except errors.CheckViolation:
        # Randfall: durch das Ersetzen (z. B. "a@b.de" -> "[EMAIL]") wird der Text zu lang
        raise HTTPException(status_code=422, detail="Der Text ist nach dem Anonymisieren zu lang.")

    return StoryCreated(
        id=story_id, text=text, masked=text != story.text,
        categories=public_names, help_offers=offers,
    )
