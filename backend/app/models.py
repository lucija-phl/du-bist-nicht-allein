# Pydantic-Modelle: beschreiben, wie Anfragen und Antworten der API aussehen.
# FastAPI prueft damit die Daten automatisch und zeigt sie in der Doku unter /docs an.
from datetime import date
from typing import Literal

from pydantic import BaseModel, Field, field_validator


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
    """Was das Formular zum Pruefen schickt. Es wird NICHTS gespeichert.

    Schritt "Geschichte": text schicken. Schritt "Kategorien": nur custom_category schicken,
    dann wird nur der Name der eigenen Kategorie geprueft.
    """
    # max. 5000 wie in der DB; kuerzer als 20 ist erlaubt, gibt aber einen Hinweis
    text: str | None = Field(default=None, max_length=5000)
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
    rank: float                  # Anzahl getroffener Keywords (je hoeher, desto passender)


class CheckResponse(BaseModel):
    findings: list[FindingOut]
    warnings: list[CheckWarning]
    suggested_categories: list[SuggestedCategory]
    ner_available: bool  # false = Namen/Orte konnten nicht geprueft werden (Modell fehlt)


# ---------------------------------------------------------------------------
# Automatisch anonymisieren: POST /stories/anonymize
# ---------------------------------------------------------------------------
class AnonymizeRequest(BaseModel):
    """Die Person will ihren Text nicht selbst aendern -> automatisch anonymisieren."""
    text: str = Field(max_length=5000)
    # Fundtexte, die stehen bleiben sollen (Fehlalarme), z. B. ["Hoffnung"].
    # Texte statt Positionen: Positionen stimmen nicht mehr, sobald sich der Text aendert.
    keep: list[str] = []


class AnonymizeResponse(BaseModel):
    text: str                   # anonymisierter Text
    replaced: list[FindingOut]  # was ersetzt wurde (Positionen beziehen sich auf den Originaltext)
    ner_available: bool         # false = Namen/Orte konnten nicht erkannt werden (Modell fehlt)


# ---------------------------------------------------------------------------
# Speichern: POST /stories
# ---------------------------------------------------------------------------
class StoryCreate(BaseModel):
    """Was das Formular beim Absenden schickt."""
    text: str
    gender_id: int | None = None
    age_group_id: int | None = None
    perpetrator_relation_id: int | None = None
    time_since_id: int | None = None
    only_digital: bool | None = None
    category_ids: list[int] = []        # gewaehlte Kategorien (Vorschlaege und/oder eigene Auswahl)
    custom_category: str | None = None  # selbst eingetragene Kategorie (optional)
    help_source_ids: list[int] = []     # "Hast du dir Hilfe geholt?" (Mehrfachauswahl)
    platform_ids: list[int] = []        # Plattformen (Mehrfachauswahl)

    @field_validator("text")
    @classmethod
    def text_pruefen(cls, v: str) -> str:
        """Leerzeichen am Rand entfernen, dann Laenge pruefen (wie in der DB: 20 bis 5000)."""
        v = v.strip()
        if not 20 <= len(v) <= 5000:
            raise ValueError("Der Text muss zwischen 20 und 5000 Zeichen lang sein.")
        return v

    @field_validator("custom_category")
    @classmethod
    def kategorie_pruefen(cls, v: str | None) -> str | None:
        """Mehrfache Leerzeichen zusammenfassen; leer -> keine eigene Kategorie."""
        if v is None:
            return None
        v = " ".join(v.split())
        if not v:
            return None
        if not 2 <= len(v) <= 50:
            raise ValueError("Die eigene Kategorie muss zwischen 2 und 50 Zeichen lang sein.")
        return v

    @field_validator("category_ids", "help_source_ids", "platform_ids")
    @classmethod
    def doppelte_entfernen(cls, v: list[int]) -> list[int]:
        """Doppelte IDs entfernen (Reihenfolge bleibt), sonst gaebe es einen DB-Fehler."""
        return list(dict.fromkeys(v))


class StoryCreated(BaseModel):
    """Antwort nach dem Speichern."""
    id: int
    text: str            # so wie gespeichert (Mail/Telefon ggf. ersetzt)
    masked: bool         # true = das Sicherheitsnetz hat etwas ersetzt
    categories: list[str]  # oeffentliche Namen (eigene, nicht freigegebene -> "Sonstige")
    help_offers: list[HelpOffer]  # passende Hilfsangebote zu den Kategorien


# ---------------------------------------------------------------------------
# Lesen: GET /stories, GET /stories/{id}
# Kategorien kommen immer mit oeffentlichem Namen (nicht freigegebene -> "Sonstige")
# ---------------------------------------------------------------------------
class StorySummary(BaseModel):
    """Ein Eintrag in der Liste (knapp, damit die Liste schnell laedt)."""
    id: int
    preview: str          # Anfang des Textes
    created_on: date
    categories: list[str]
    platforms: list[str]


class StoryList(BaseModel):
    items: list[StorySummary]
    total: int            # wie viele Geschichten insgesamt zum Filter passen (fuer Seitenanzeige)
    limit: int
    offset: int


class StoryDetail(BaseModel):
    """Vollstaendige Geschichte zum Oeffnen. Auswahlwerte als Namen, nicht als IDs."""
    id: int
    text: str
    created_on: date
    gender: str | None
    age_group: str | None
    perpetrator_relation: str | None
    time_since: str | None
    only_digital: bool | None
    categories: list[str]
    platforms: list[str]
    help_sources: list[str]


# ---------------------------------------------------------------------------
# Grafiken: GET /stats
# ---------------------------------------------------------------------------
StatsDimension = Literal[
    "category", "platform", "help_source",                       # Mehrfachauswahl
    "gender", "age_group", "perpetrator_relation", "time_since",  # Einfachauswahl
    "only_digital",
]


class StatsGroup(BaseModel):
    name: str
    count: int


class StatsResponse(BaseModel):
    group_by: StatsDimension
    total: int               # Anzahl passender Geschichten
    groups: list[StatsGroup]  # bei Mehrfachauswahl kann eine Geschichte in mehreren Gruppen zaehlen
