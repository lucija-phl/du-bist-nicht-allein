# Pydantic-Modelle: beschreiben, wie Anfragen und Antworten der API aussehen.
# FastAPI prueft damit die Daten automatisch und zeigt sie in der Doku unter /docs an.
from typing import Literal

from pydantic import BaseModel, Field


class Option(BaseModel):
    """Ein Auswahlwert im Formular, z. B. {"id": 1, "name": "weiblich"}."""
    id: int
    name: str


class OptionsResponse(BaseModel):
    """Alle Auswahlwerte, die das Formular zum Teilen einer Geschichte braucht."""
    genders: list[Option]
    age_groups: list[Option]
    perpetrator_relations: list[Option]
    time_since: list[Option]
    help_sources: list[Option]   # "Hast du dir Hilfe geholt?" (Mehrfachauswahl)
    platforms: list[Option]      # Mehrfachauswahl
    categories: list[Option]     # nur freigegebene Kategorien


class HelpOffer(BaseModel):
    """Ein Hilfsangebot, das passend zur Kategorie angezeigt wird."""
    id: int
    name: str
    url: str
    description: str | None = None  # Beschreibung ist optional


# ---------------------------------------------------------------------------
# Pruefmodul: POST /stories/check
# ---------------------------------------------------------------------------
class CheckRequest(BaseModel):
    """Was das Formular zum Pruefen schickt. Es wird NICHTS gespeichert."""
    # max. 5000 wie in der DB; kuerzer als 20 ist erlaubt, gibt aber einen Hinweis
    text: str = Field(max_length=5000)
    custom_category: str | None = Field(default=None, max_length=50)  # eigene Kategorie (optional)


class FindingOut(BaseModel):
    """Eine Fundstelle, die das Frontend im Text markieren kann."""
    field: Literal["text", "custom_category"]  # wo die Fundstelle liegt
    type: str          # PERSON, ORT, ORGANISATION, EMAIL, TELEFON, URL, HANDLE
    text: str          # gefundenes Textstueck
    start: int         # Position (Zeichen) im jeweiligen Feld
    end: int
    suggestion: str    # Ersatzvorschlag, z. B. "[PERSON]"
    auto_masked: bool  # true = wird beim Speichern automatisch ersetzt (nur Mail/Telefon)


class CheckWarning(BaseModel):
    """Ein Hinweis an die Person. code fuer das Frontend, message als fertiger Text."""
    code: str
    message: str


class SuggestedCategory(BaseModel):
    id: int
    name: str
    matched_keywords: list[str]  # erklaert, warum die Kategorie vorgeschlagen wird
    rank: float


class CheckResponse(BaseModel):
    findings: list[FindingOut]
    warnings: list[CheckWarning]
    suggested_categories: list[SuggestedCategory]
    ner_available: bool  # false = Namen/Orte konnten nicht geprueft werden (Modell fehlt)
