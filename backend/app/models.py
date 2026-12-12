# Pydantic-Modelle: beschreiben, wie Anfragen und Antworten der API aussehen.
# FastAPI prueft damit die Daten automatisch und zeigt sie in der Doku unter /docs an.
from pydantic import BaseModel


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
