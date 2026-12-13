"""Pruefmodul fuer potenziell doxxende Inhalte.

Aufgaben:
- find_pii():      findet Fundstellen und liefert HINWEISE (Regex + spaCy). Die Person entscheidet selbst.
- mask_findings(): ersetzt ausgewaehlte Funde, z. B. wenn die Person "automatisch anonymisieren" waehlt
                   (Fehlalarme wie "Hoffnung" kann sie vorher abwaehlen).
- mask_hard_pii(): kleines Sicherheitsnetz beim Speichern. Ersetzt NUR Mailadressen und
                   Telefonnummern (nur Regex, kein spaCy -> keine Fehler wie "Hoffnung" als Ort).
"""
import logging
import re
from dataclasses import dataclass

from app.services.category_match import normalize, similar

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# Regex-Muster fuer Dinge mit festem Format
# ---------------------------------------------------------------------------
EMAIL_RE = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)*\.[A-Za-z]{2,}")

# Kandidaten fuer Telefonnummern: optional "(" , dann + oder 0, dann Ziffern mit Leerzeichen, / - ( ).
# Bewusst KEIN Punkt erlaubt, damit Datumsangaben wie 12.03.2020 nicht treffen.
PHONE_CANDIDATE_RE = re.compile(r"(?<![\w+(])\(?(?:\+|0)[\d\s/()\-]{5,}\d(?!\w)")

URL_RE = re.compile(r"(?:https?://|www\.)\S+", re.IGNORECASE)

# @Handles wie @lisa_m; (?<!\w) verhindert Treffer mitten in einer Mailadresse
HANDLE_RE = re.compile(r"(?<![\w@])@[A-Za-z0-9_.]{2,30}")

# spaCy-Label -> unser Typ. MISC ("Sonstiges") wird gesondert behandelt, siehe _find_entities
SPACY_LABELS = {"PER": "PERSON", "LOC": "ORT", "ORG": "ORGANISATION"}

# Ein Treffer zaehlt nur, wenn mind. ein Wort davon ein Eigenname/Nomen ist.
# Grund: spaCy meldet z. B. "Schreibt" am Satzanfang als Person, obwohl es ein Verb ist.
NAME_LIKE_POS = {"PROPN", "NOUN", "X"}

# Allgemeine Woerter fuer Personen: verraten niemanden, spaCy haelt sie aber manchmal fuer Namen
# ("Papa", "Mein Bruder"). Am Rand eines Treffers werden sie abgeschnitten: "Bruder Thomas" -> "Thomas".
GENERIC_PERSON_WORDS = {
    "mama", "mutti", "mutter", "papa", "vati", "vater", "eltern", "bruder", "schwester", "geschwister",
    "oma", "opa", "omi", "opi", "tante", "onkel", "cousin", "cousine", "sohn", "tochter", "kind", "kinder",
    "freund", "freundin", "freunde", "ex", "partner", "partnerin", "mann", "frau", "typ", "junge", "mädchen",
    "chef", "chefin", "kollege", "kollegin", "lehrer", "lehrerin", "nachbar", "nachbarin", "trainer",
    "trainerin", "mitschüler", "mitschülerin", "klassenkamerad", "klassenkameradin", "fremder", "fremde",
    "polizei", "polizist", "polizistin", "internet",
}

# Pronomen und Artikel, die spaCy am Satzanfang manchmal fuer Namen haelt ("Jemand", "Mein Bruder").
# Bewusst nicht spaCys allgemeine Stoppwortliste: die enthaelt auch Namen wie "Will".
FUNCTION_WORDS = {
    "jemand", "niemand", "irgendwer", "irgendjemand", "jeder", "jede", "jedes", "keiner", "keine",
    "man", "alle", "wer", "ich", "du", "er", "sie", "es", "wir", "ihr",
    "der", "die", "das", "den", "dem", "des", "ein", "eine", "einen", "einem", "einer", "eines",
    "mein", "meine", "meinen", "meinem", "meiner", "meines", "dein", "deine", "deinen", "deinem", "deiner",
    "sein", "seine", "seinen", "seinem", "seiner", "ihre", "ihren", "ihrem", "ihrer",
    "unser", "unsere", "unseren", "unserem", "unserer", "euer", "eure", "euren", "eurem", "eurer",
}

# Fachbegriffe rund um digitale Gewalt, die spaCy nicht kennt und dann fuer Namen oder Orte haelt
# ("cybermobbing" als Person, "Sexting-Bilder" als Ort). Dazu kommen beim Pruefen alle Kategorienamen,
# Keywords und Plattformen aus der Datenbank (Parameter ignore von find_pii).
TERMS = {
    "cybermobbing", "cyberstalking", "cybergrooming", "cybermobber", "mobbing", "stalking", "stalker",
    "grooming", "doxxing", "doxing", "hatespeech", "hate speech", "shitstorm", "sexting", "sextortion",
    "nudes", "dickpic", "dickpics", "deepfake", "deepfakes", "catfishing", "phishing", "hacking", "hacker",
    "ghosting", "trolling", "troll", "trolle", "screenshot", "screenshots", "spam", "fake-profil",
    "fakeprofil", "fake-account", "revenge porn", "upskirting", "bodyshaming", "slutshaming", "outing",
    "swatting", "spyware", "stalkerware", "hashtag", "story", "stories", "reel", "reels", "post", "posts",
    "chat", "chats", "dm", "dms", "selfie", "selfies", "account", "accounts", "profil", "follower",
    "online-spiel", "scam", "scammer", "face-swap", "faceswap",
}

# Ab dieser Laenge zaehlen auch Tippfehler ("Cybermobing") und Zusammensetzungen ("Cybermobbingfall")
MIN_TERM_LENGTH_FUZZY = 7
MIN_TERM_LENGTH_PREFIX = 6

# Typen, die das Sicherheitsnetz beim Speichern automatisch ersetzt
HARD_PII_TYPES = {"EMAIL", "TELEFON"}

# Unsere eigenen Platzhalter (z. B. "[PERSON]"). spaCy haelt Teile davon sonst fuer Namen
# ("[" als Person, "ORT" als Organisation); dann wuerde nach jedem Ersetzen erneut etwas gefunden.
PLACEHOLDER_RE = re.compile(r"\[(?:PERSON|ORT|ORGANISATION|EMAIL|TELEFON|LINK|HANDLE)\]", re.IGNORECASE)


@dataclass
class Finding:
    """Eine Fundstelle im Text."""
    type: str        # PERSON, ORT, ORGANISATION, EMAIL, TELEFON, URL, HANDLE
    text: str        # gefundenes Textstueck
    start: int       # Position im Text (Zeichen), damit das Frontend markieren kann
    end: int
    suggestion: str  # Ersatzvorschlag, z. B. "[PERSON]"


# ---------------------------------------------------------------------------
# spaCy-Modell: wird EINMAL beim Start geladen (dauert einige Sekunden)
# ---------------------------------------------------------------------------
_nlp = None


def load_model() -> None:
    """Laedt das deutsche spaCy-Modell. Fehlt es, laeuft die Pruefung nur mit Regex weiter."""
    global _nlp
    try:
        import spacy
        _nlp = spacy.load("de_core_news_md")
        logger.info("spaCy-Modell de_core_news_md geladen.")
    except Exception as exc:  # z. B. Modell nicht installiert
        _nlp = None
        logger.warning("spaCy-Modell nicht verfuegbar, Namen/Orte werden nicht erkannt: %s", exc)


def model_loaded() -> bool:
    return _nlp is not None


# ---------------------------------------------------------------------------
# Suche
# ---------------------------------------------------------------------------
def _find_phones(text: str) -> list[Finding]:
    """Telefonnummern: Kandidaten per Regex, dann Ziffern zaehlen (7 bis 15 = plausibel)."""
    results = []
    for m in PHONE_CANDIDATE_RE.finditer(text):
        candidate = m.group().strip()
        digits = sum(ch.isdigit() for ch in candidate)
        if 7 <= digits <= 15:
            start = m.start() + (len(m.group()) - len(m.group().lstrip()))
            results.append(Finding("TELEFON", candidate, start, start + len(candidate), "[TELEFON]"))
    return results


def _find_regex(text: str) -> list[Finding]:
    """Alle Dinge mit festem Format: Mail, Telefon, Link, @Handle."""
    findings = [Finding("EMAIL", m.group(), m.start(), m.end(), "[EMAIL]") for m in EMAIL_RE.finditer(text)]
    findings += _find_phones(text)
    findings += [Finding("URL", m.group(), m.start(), m.end(), "[LINK]") for m in URL_RE.finditer(text)]
    findings += [Finding("HANDLE", m.group(), m.start(), m.end(), "[HANDLE]") for m in HANDLE_RE.finditer(text)]
    return findings


def _known_terms(ignore: set[str]) -> set[str]:
    """Feste Fachbegriffe plus Woerter aus der Datenbank, normalisiert (klein, ohne Bindestrich usw.)."""
    return {n for n in (normalize(w) for w in TERMS | ignore) if n}


def _is_term(word: str, known: set[str]) -> bool:
    """Wort ist ein Fachbegriff: genau, mit Tippfehler, als Teil vor einem Bindestrich oder als Anfang.

    Beispiele: "cybermobbing", "Doxing", "Cybermobing", "Sexting-Bilder", "Cybermobbingfall".
    """
    n = normalize(word)
    if not n:
        return False
    if n in known:
        return True
    # Zusammensetzung mit Bindestrich: der erste Teil entscheidet ("Sexting-Bilder", "Doxxing-Opfer")
    first = re.split(r"[-\u2010-\u2014/]", word, maxsplit=1)[0]
    if first != word and normalize(first) in known:
        return True
    for k in known:
        if len(k) >= MIN_TERM_LENGTH_PREFIX and n.startswith(k):
            return True  # "Cybermobbingfall"
        if len(k) >= MIN_TERM_LENGTH_FUZZY and abs(len(k) - len(n)) <= 1 and similar(k, n):
            return True  # Tippfehler
    return False


def _find_entities(text: str, ignore: set[str]) -> list[Finding]:
    """Personen, Orte, Organisationen per spaCy (Named Entity Recognition)."""
    if _nlp is None:
        return []
    known = _known_terms(ignore)
    placeholders = [(m.start(), m.end()) for m in PLACEHOLDER_RE.finditer(text)]

    def free(token) -> bool:
        """Token liegt nicht in einem unserer Platzhalter."""
        return not any(s <= token.idx < e for s, e in placeholders)

    doc = _nlp(text)
    findings = []
    for ent in doc.ents:
        if ent.label_ == "MISC":
            findings += _names_in_misc(ent, known, free)
            continue
        typ = SPACY_LABELS.get(ent.label_)
        if not typ:
            continue
        # Treffer an Platzhaltern aufteilen: "[PERSON] Becker" -> "Becker"
        for run in _runs(ent, free, known):
            if not any(t.pos_ in NAME_LIKE_POS for t in run):
                continue  # nur ein Verb wie "Schreibt"
            start, end = run[0].idx, run[-1].idx + len(run[-1].text)
            # Plattformen ("Instagram") und Fachbegriffe ("Hate Speech") verraten niemanden -> kein Hinweis
            if text[start:end].lower() not in ignore and not _is_term(text[start:end], known):
                findings.append(Finding(typ, text[start:end], start, end, f"[{typ}]"))
    return findings + _missed_names(doc, known, free)


def _missed_names(doc, known: set[str], free) -> list[Finding]:
    """Eigennamen, die die Namenserkennung uebersehen hat, trotzdem als PERSON melden.

    spaCy erkennt die Wortart "Eigenname" (PROPN) zuverlaessiger als die Namen selbst:
    In "Paul macht Cybermobbing." ist Paul PROPN, aber kein Treffer der Namenserkennung.
    Aufeinanderfolgende Eigennamen werden zu einem Fund ("Paul Schmidt").
    """
    in_entity = {token.i for ent in doc.ents for token in ent}
    findings, run = [], []
    for token in list(doc) + [None]:  # None am Ende schliesst die letzte Gruppe ab
        if (token is not None and token.pos_ == "PROPN" and token.i not in in_entity and free(token)
                and sum(ch.isalpha() for ch in token.text) >= 2 and not _not_a_name(token, known)):
            run.append(token)
            continue
        if run:
            start, end = run[0].idx, run[-1].idx + len(run[-1].text)
            findings.append(Finding("PERSON", doc.text[start:end], start, end, "[PERSON]"))
            run = []
    return findings


def _not_a_name(token, known: set[str]) -> bool:
    """Satzzeichen, Fuellwort ("Jemand", "mein"), Personenwort ("Papa") oder Fachbegriff ("cybermobbing")."""
    word = token.text.lower()
    return (token.is_punct or word in FUNCTION_WORDS or word in GENERIC_PERSON_WORDS
            or _is_term(token.text, known))


def _runs(ent, free, known: set[str]) -> list[list]:
    """Zusammenhaengende Tokens eines Treffers, die free() erfuellen.

    Am Rand werden Woerter abgeschnitten, die kein Name sind: "Mein Bruder" -> nichts,
    "Mein Bruder Thomas" -> "Thomas", "Jemand" -> nichts.
    """
    runs, run = [], []
    for token in list(ent) + [None]:  # None am Ende schliesst die letzte Gruppe ab
        if token is not None and free(token):
            run.append(token)
            continue
        while run and _not_a_name(run[0], known):
            run.pop(0)
        while run and _not_a_name(run[-1], known):
            run.pop()
        if run:
            runs.append(run)
        run = []
    return runs


def _names_in_misc(ent, known: set[str], free=lambda token: True) -> list[Finding]:
    """Namen in MISC-Treffern finden.

    spaCy erkennt "Mein Ex Thomas Becker" oft als Ganzes als MISC statt "Thomas Becker" als PER.
    Deshalb: aufeinanderfolgende Eigennamen (Wortart PROPN) darin als PERSON melden.
    Bei "WhatsApp Nacktbilder" (auch MISC) gibt es keine PROPN -> kein Fehlalarm.
    """
    findings, run = [], []
    for token in list(ent) + [None]:  # None am Ende schliesst die letzte Gruppe ab
        if token is not None and token.pos_ == "PROPN" and free(token) and not _not_a_name(token, known):
            run.append(token)
            continue
        if run:
            start, end = run[0].idx, run[-1].idx + len(run[-1].text)
            findings.append(Finding("PERSON", ent.doc.text[start:end], start, end, "[PERSON]"))
            run = []
    return findings


def _remove_overlaps(findings: list[Finding]) -> list[Finding]:
    """Bei Ueberschneidungen den laengeren Fund behalten (z. B. Mail statt Name darin)."""
    result: list[Finding] = []
    for f in sorted(findings, key=lambda f: (f.start, -(f.end - f.start))):
        if result and f.start < result[-1].end:
            continue  # liegt (teilweise) im vorherigen, laengeren Fund
        result.append(f)
    return result


def find_pii(text: str, ignore: set[str] | None = None) -> list[Finding]:
    """Findet alle potenziell doxxenden Stellen. ignore: Woerter ohne Hinweis (kleingeschrieben)."""
    ignore = ignore or set()
    return _remove_overlaps(_find_regex(text) + _find_entities(text, ignore))


def mask_findings(text: str, findings: list[Finding]) -> str:
    """Ersetzt die uebergebenen Funde durch ihren Vorschlag (z. B. "[PERSON]")."""
    # von hinten ersetzen, damit sich die Positionen davor nicht verschieben
    for f in sorted(findings, key=lambda f: f.start, reverse=True):
        text = text[: f.start] + f.suggestion + text[f.end:]
    return text


def mask_hard_pii(text: str) -> str:
    """Sicherheitsnetz: ersetzt NUR Mailadressen und Telefonnummern (kein spaCy)."""
    hard = [f for f in _remove_overlaps(_find_regex(text)) if f.type in HARD_PII_TYPES]
    return mask_findings(text, hard)
