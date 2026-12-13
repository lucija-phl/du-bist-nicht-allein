# Pydantic-Modelle: beschreiben, wie Anfragen und Antworten der API aussehen.
# FastAPI prueft damit die Daten automatisch und zeigt sie in der Doku unter /docs an.
from datetime import date
from typing import Literal

from pydantic import BaseModel, Field, field_validator, model_validator

MAX_CATEGORIES = 3  # "Welche Arten ... beschreiben dein Erlebnis am besten?" max. 3 (eigene zaehlt mit)
MAX_PLATFORMS = 3   # "Auf welchen Plattformen ...?" max. 3


class Option(BaseModel):
    """Ein Auswahlwert im Formular, z. B. {"id": 3, "name": "weiblich"}."""
    id: int
    name: str


class CategoryOption(Option):
    """Kategorie mit Glossar-Erklaerung (wird nur in der DB gepflegt)."""
    description: str | None = None


class CategoryGroup(CategoryOption):
    """Hauptkategorie mit ihren Unterkategorien.

    Gewaehlt werden die Unterkategorien. Hat eine Hauptkategorie keine (z. B. "Sonstige"),
    wird sie selbst gewaehlt.
    """
    subcategories: list[CategoryOption]


class OptionsResponse(BaseModel):
    """Alle Auswahlwerte, die das Formular zum Teilen einer Geschichte braucht."""
    genders: list[Option]
    age_groups: list[Option]
    perpetrator_relations: list[Option]
    time_since: list[Option]       # nur fragen, wenn die Erfahrung in der Vergangenheit liegt
    frequencies: list[Option]
    help_sources: list[Option]     # Hilfe-Tabelle: Zeilen (Familie, Polizei, ...)
    help_ratings: list[Option]     # Hilfe-Tabelle: Spalten (hat geholfen, ...)
    platforms: list[Option]        # max. 3
    categories: list[CategoryGroup]  # Hauptkategorien mit Unterkategorien (nur freigegebene), max. 3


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
    name: str                    # Unterkategorie (bzw. "Sonstige")
    parent: str | None           # Hauptkategorie, z. B. "Cybermobbing" fuer "Beleidigung"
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
class HelpAnswer(BaseModel):
    """Eine Zeile der Hilfe-Tabelle: Stelle + Bewertung, z. B. Polizei / hat geholfen."""
    help_source_id: int
    help_rating_id: int


class StoryCreate(BaseModel):
    """Was das Formular beim Absenden schickt. Alles ausser text ist freiwillig."""
    text: str
    gender_id: int | None = None
    age_group_id: int | None = None
    perpetrator_relation_id: int | None = None
    only_digital: bool | None = None    # false = auch analoge Gewalt erlebt
    ongoing: bool | None = None         # true = dauert noch an
    time_since_id: int | None = None    # nur, wenn ongoing nicht true ist
    frequency_id: int | None = None
    # gewaehlte Unterkategorien (Vorschlaege und/oder eigene Auswahl); eine Hauptkategorie nur,
    # wenn sie keine Unterkategorien hat ("Sonstige")
    category_ids: list[int] = []
    custom_category: str | None = None  # selbst eingetragene Kategorie (optional, zaehlt zu den max. 3)
    help: list[HelpAnswer] = []         # Hilfe-Tabelle, jede Stelle hoechstens einmal
    platform_ids: list[int] = []        # max. 3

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

    @field_validator("category_ids", "platform_ids")
    @classmethod
    def doppelte_entfernen(cls, v: list[int]) -> list[int]:
        """Doppelte IDs entfernen (Reihenfolge bleibt), sonst gaebe es einen DB-Fehler."""
        return list(dict.fromkeys(v))

    @field_validator("platform_ids")
    @classmethod
    def plattformen_pruefen(cls, v: list[int]) -> list[int]:
        if len(v) > MAX_PLATFORMS:
            raise ValueError(f"Bitte waehle hoechstens {MAX_PLATFORMS} Plattformen.")
        return v

    @field_validator("help")
    @classmethod
    def hilfe_pruefen(cls, v: list[HelpAnswer]) -> list[HelpAnswer]:
        """Pro Stelle nur eine Bewertung (in der Tabelle eine Antwort pro Zeile)."""
        sources = [h.help_source_id for h in v]
        if len(sources) != len(set(sources)):
            raise ValueError("Jede Hilfe-Stelle darf nur einmal bewertet werden.")
        return v

    @model_validator(mode="after")
    def zusammen_pruefen(self):
        """Regeln, die mehrere Felder betreffen."""
        if len(self.category_ids) + (1 if self.custom_category else 0) > MAX_CATEGORIES:
            raise ValueError(f"Bitte waehle hoechstens {MAX_CATEGORIES} Kategorien "
                             "(eine eigene Kategorie zaehlt mit).")
        if self.ongoing and self.time_since_id is not None:
            raise ValueError("Wenn deine Erfahrung noch andauert, gibt es keine Angabe, "
                             "wie lange sie zurueckliegt.")
        return self


class StoryCreated(BaseModel):
    """Antwort nach dem Speichern."""
    id: int
    text: str            # so wie gespeichert (Mail/Telefon ggf. ersetzt)
    masked: bool         # true = das Sicherheitsnetz hat etwas ersetzt
    categories: list[str]     # Hauptkategorien (eigene, nicht freigegebene -> "Sonstige")
    subcategories: list[str]  # Unterkategorien (eigene erscheinen hier nicht)
    help_offers: list[HelpOffer]  # passende Hilfsangebote zu den Kategorien
    # Nur EINMAL in dieser Antwort sichtbar (die DB speichert nur den Hash).
    # Das Frontend muss ihn der Person anzeigen, damit sie die Geschichte spaeter loeschen kann.
    delete_code: str


# ---------------------------------------------------------------------------
# Loeschen: POST /stories/delete
# ---------------------------------------------------------------------------
class DeleteRequest(BaseModel):
    """Loesch-Code, den die Person nach dem Absenden bekommen hat (Bindestriche/Leerzeichen egal)."""
    delete_code: str = Field(max_length=50)


class DeleteResponse(BaseModel):
    deleted: bool


# ---------------------------------------------------------------------------
# Lesen: GET /stories, GET /stories/{id}
# Kategorien kommen immer mit oeffentlichem Namen (nicht freigegebene -> "Sonstige"):
# categories = Hauptkategorien, subcategories = Unterkategorien
# ---------------------------------------------------------------------------
class StorySummary(BaseModel):
    """Ein Eintrag in der Liste (knapp, damit die Liste schnell laedt)."""
    id: int
    preview: str          # Anfang des Textes
    created_on: date
    categories: list[str]
    subcategories: list[str]
    platforms: list[str]


class CloudPoint(BaseModel):
    """Ein Punkt der Wolke: nur was zum Zeichnen noetig ist. Den Text holt das Frontend
    erst beim Klick ueber GET /stories/{id} (spart Datenmenge beim Laden der Seite)."""
    id: int
    categories: list[str]     # Hauptkategorien: bestimmen, in welcher Wolke der Punkt liegt
    subcategories: list[str]  # fuer die Anzeige in der Liste
    created_on: date          # fuer die Listenansicht


class StoryList(BaseModel):
    items: list[StorySummary]
    total: int            # wie viele Geschichten insgesamt zum Filter passen (fuer Seitenanzeige)
    limit: int
    offset: int


class HelpAnswerOut(BaseModel):
    """Eine Zeile der Hilfe-Tabelle mit Namen statt IDs."""
    source: str
    rating: str


class StoryDetail(BaseModel):
    """Vollstaendige Geschichte zum Oeffnen. Auswahlwerte als Namen, nicht als IDs."""
    id: int
    text: str
    created_on: date
    gender: str | None
    age_group: str | None
    perpetrator_relation: str | None
    only_digital: bool | None
    ongoing: bool | None
    time_since: str | None
    frequency: str | None
    categories: list[str]
    subcategories: list[str]
    platforms: list[str]
    help: list[HelpAnswerOut]


# ---------------------------------------------------------------------------
# Grafiken: GET /stats
# ---------------------------------------------------------------------------
StatsDimension = Literal[
    "category",     # Hauptkategorien
    "subcategory",  # Unterkategorien (und "Sonstige"); mit category_id-Filter z. B. nur Cybermobbing
    "platform",                                                   # Mehrfachauswahl
    "gender", "age_group", "perpetrator_relation", "time_since", "frequency",  # Einfachauswahl
    "only_digital", "ongoing",                                    # ja/nein
    "help_source",  # wie oft jede Hilfe-Stelle genutzt wurde (ohne "nicht in Anspruch genommen")
    "help_rating",  # Bewertungen; mit help_source_id-Filter nur fuer diese Stelle(n)
]


class StatsGroup(BaseModel):
    name: str
    count: int


class StatsResponse(BaseModel):
    group_by: StatsDimension
    total: int               # Anzahl passender Geschichten
    groups: list[StatsGroup]  # bei Mehrfachauswahl kann eine Geschichte in mehreren Gruppen zaehlen
