# Endpunkte rund um Geschichten. Bisher: Pruefung vor dem Veroeffentlichen.
# WICHTIG Datenschutz: Texte werden hier weder gespeichert noch geloggt.
from fastapi import APIRouter, Depends
from psycopg2.extensions import connection

from app.db import get_conn
from app.models import CheckRequest, CheckResponse, CheckWarning, FindingOut, SuggestedCategory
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
