"""Tests fuer das Pruefmodul (ohne Datenbank).

Ausfuehren im Ordner backend/:  python -m pytest
"""
import pytest

from app.services import anonymize
from app.services.anonymize import Finding, find_pii, mask_findings, mask_hard_pii


def types(text: str, ignore: set[str] | None = None) -> list[str]:
    """Hilfsfunktion: nur die Typen der Fundstellen."""
    return [f.type for f in find_pii(text, ignore)]


# ---------------------------------------------------------------------------
# Sicherheitsnetz (mask_hard_pii): nur Mail und Telefon
# ---------------------------------------------------------------------------
def test_email_wird_ersetzt():
    assert mask_hard_pii("Schreib mir an lisa.m@example.de bitte") == "Schreib mir an [EMAIL] bitte"


@pytest.mark.parametrize("nummer", [
    "+49 176 12345678",
    "0176/1234567",
    "0176-123 45 67",
    "(030) 1234567",
    "0049 30 1234567",
])
def test_telefonnummern_werden_ersetzt(nummer):
    assert mask_hard_pii(f"Er rief von {nummer} an.") == "Er rief von [TELEFON] an."


@pytest.mark.parametrize("text", [
    "Am 12.03.2020 fing es an.",            # Datum
    "Das ging von 2019-2021 so.",           # Zeitraum
    "Seit 3 Jahren und 0 Tagen Ruhe.",      # kurze Zahlen
    "Postleitzahl 10115 ist hier egal.",    # beginnt nicht mit 0/+
])
def test_keine_falschen_telefonnummern(text):
    assert mask_hard_pii(text) == text


def test_sicherheitsnetz_ersetzt_keine_woerter():
    # Wichtigste Bedingung: das Sicherheitsnetz nutzt KEIN spaCy,
    # Woerter wie "Hoffnung" oder Orte bleiben unveraendert
    text = "Ich hatte keine Hoffnung mehr, als ich in Berlin bei Anna war."
    assert mask_hard_pii(text) == text


# ---------------------------------------------------------------------------
# Automatisch anonymisieren (mask_findings): ersetzt genau die uebergebenen Funde
# ---------------------------------------------------------------------------
def test_mask_findings_ersetzt_mehrere_funde():
    text = "Anna wohnt in Leipzig."
    funde = [Finding("PERSON", "Anna", 0, 4, "[PERSON]"), Finding("ORT", "Leipzig", 14, 21, "[ORT]")]
    # Reihenfolge der Funde egal, Positionen duerfen sich nicht verschieben
    assert mask_findings(text, list(reversed(funde))) == "[PERSON] wohnt in [ORT]."


def test_mask_findings_name_zweimal():
    text = "Anna schrieb, dann rief Anna an."
    funde = [Finding("PERSON", "Anna", 0, 4, "[PERSON]"), Finding("PERSON", "Anna", 24, 28, "[PERSON]")]
    assert mask_findings(text, funde) == "[PERSON] schrieb, dann rief [PERSON] an."


def test_mask_findings_ohne_funde():
    assert mask_findings("Nichts zu ersetzen.", []) == "Nichts zu ersetzen."


# ---------------------------------------------------------------------------
# Hinweise (find_pii): Regex-Teil
# ---------------------------------------------------------------------------
def test_link_und_handle_werden_gefunden():
    assert types("Sein Profil: https://example.com/lisa und @lisa_m") == ["URL", "HANDLE"]


def test_handle_nicht_in_mailadresse():
    # "@example" in der Mail darf kein eigener HANDLE-Fund sein
    assert types("Mail: lisa@example.de") == ["EMAIL"]


def test_positionen_stimmen():
    text = "Ruf 0176 1234567 an"
    (f,) = find_pii(text)
    assert text[f.start:f.end] == "0176 1234567"


# ---------------------------------------------------------------------------
# Hinweise (find_pii): spaCy-Teil, wird uebersprungen wenn das Modell fehlt
# ---------------------------------------------------------------------------
@pytest.fixture(scope="module")
def modell():
    anonymize.load_model()
    if not anonymize.model_loaded():
        pytest.skip("spaCy-Modell de_core_news_md nicht installiert")


def test_name_und_ort_werden_erkannt(modell):
    found = types("Mein Ex Thomas Becker hat mich in Hamburg verfolgt.")
    assert "PERSON" in found
    assert "ORT" in found


def test_name_nach_mein_ex(modell):
    # spaCy stuft "Mein Ex Thomas" als MISC ein; der Name muss trotzdem gefunden werden
    found = find_pii("Mein Ex Thomas hat mir geschrieben.")
    assert [(f.type, f.text) for f in found] == [("PERSON", "Thomas")]


def test_misc_ohne_namen_kein_fehlalarm(modell):
    # "WhatsApp Nacktbilder" ist auch MISC, enthaelt aber keinen Namen
    found = find_pii("Er hat auf WhatsApp Nacktbilder verschickt.", ignore={"whatsapp"})
    assert all(f.type != "PERSON" for f in found)


def test_verb_am_satzanfang_kein_name(modell):
    # spaCy haelt "Schreibt" hier faelschlich fuer eine Person (ist aber ein Verb)
    found = find_pii("Er hat mir auf Instagram ständig Nachrichten geschickt. "
                     "Schreibt mir gern an hilfe.lisa@example.de oder ruft an.")
    assert all(f.text != "Schreibt" for f in found)


def test_plattformen_werden_ignoriert(modell):
    found = find_pii("Er hat mir auf Instagram geschrieben.", ignore={"instagram"})
    assert all(f.text != "Instagram" for f in found)


# ---------------------------------------------------------------------------
# Platzhalter wie "[PERSON]" sind kein Fund (sonst endlose Pruef-Schleife)
# ---------------------------------------------------------------------------
@pytest.mark.parametrize("text", [
    "Mein Ex Thomas hat Bilder von mir an die Firma Müller GmbH geschickt. Lisa aus Berlin hat geholfen.",
    "Seit Wochen schreibt mir Thomas Becker auf Instagram und weiß, wo ich in Leipzig wohne.",
])
def test_nach_dem_ersetzen_ist_ruhe(modell, text):
    # hoechstens zweimal ersetzen (spaCy erkennt manche Namen erst im neuen Satz), dann nichts mehr
    for _ in range(2):
        text = mask_findings(text, find_pii(text, {"instagram"}))
    assert find_pii(text, {"instagram"}) == []
    assert "]PERSON]" not in text and "[[" not in text


def test_platzhalter_in_jeder_schreibweise_kein_fund(modell):
    text = "Mein Ex [Person] hat mich in [ort] bedroht, [PERSON] auch, Firma [ORGANISATION]."
    assert find_pii(text) == []


def test_name_neben_platzhalter_wird_gefunden(modell):
    found = find_pii("Mein Ex hat mich bedroht, [PERSON] Becker auch.")
    assert [(f.type, f.text) for f in found] == [("PERSON", "Becker")]


def test_satzzeichen_teilen_keinen_ort(modell):
    found = find_pii("Ich war mit Anna in St. Pauli.")
    assert ("ORT", "St. Pauli") in [(f.type, f.text) for f in found]


# ---------------------------------------------------------------------------
# Fehlalarme: Pronomen und allgemeine Personenwoerter sind kein Name
# ---------------------------------------------------------------------------
@pytest.mark.parametrize("anfang", ["Jemand", "Papa", "Mein Bruder"])
def test_allgemeine_woerter_kein_name(modell, anfang):
    text = f"{anfang} hat mir auf Instagram geschrieben, dass er weiß, wo ich wohne."
    assert find_pii(text, {"instagram"}) == []


@pytest.mark.parametrize("anfang, name", [
    ("Mein Bruder Thomas", "Thomas"),
    ("Herr Schmidt", "Schmidt"),
    ("Will", "Will"),  # Name, obwohl auch ein deutsches Wort
])
def test_namen_werden_weiter_gefunden(modell, anfang, name):
    text = f"{anfang} hat mir auf Instagram geschrieben, dass er weiß, wo ich wohne."
    assert [f.text for f in find_pii(text, {"instagram"})] == [name]


# ---------------------------------------------------------------------------
# Fehlalarme: Fachbegriffe rund um digitale Gewalt sind kein Name und kein Ort
# (spaCy kennt sie nicht und haelt sie sonst fuer Eigennamen)
# ---------------------------------------------------------------------------
def pairs(text: str, ignore: set[str] | None = None) -> list[tuple[str, str]]:
    return [(f.type, f.text) for f in find_pii(text, ignore)]


def test_fachbegriff_kleingeschrieben_kein_name(modell):
    assert pairs("Lisa macht cybermobbing .") == [("PERSON", "Lisa")]


def test_fachbegriff_am_satzanfang_kein_name(modell):
    found = pairs("Doxxing durch Jana aus Leipzig.")
    assert ("PERSON", "Jana") in found
    assert ("ORT", "Leipzig") in found
    assert all(text != "Doxxing" for _, text in found)


def test_fachbegriff_mit_bindestrich_kein_ort(modell):
    assert pairs("Mein Ex hat Sexting-Bilder verbreitet.") == []


def test_fachbegriff_mit_tippfehler(modell):
    assert all(text != "Cybermobing" for _, text in pairs("Lisa macht Cybermobing in der Schule."))


def test_begriff_aus_der_datenbank(modell):
    # Woerter aus der Datenbank (Kategorien, Keywords) kommen ueber ignore dazu
    text = "Danach kam ein riesiger Flamewar gegen mich."
    assert all(text_ != "Flamewar" for _, text_ in pairs(text, {"flamewar"}))


# ---------------------------------------------------------------------------
# Namen, die spaCys Namenserkennung uebersieht (Wortart ist aber "Eigenname")
# ---------------------------------------------------------------------------
@pytest.mark.parametrize("text", [
    "Paul macht Cybermobbing.",
    "Seit Monaten schreibt mir Paul jeden Tag Nachrichten.",
    "paul hat mir geschrieben.",
])
def test_uebersehener_name_wird_gefunden(modell, text):
    assert [(f.type, f.text.lower()) for f in find_pii(text)] == [("PERSON", "paul")]


@pytest.mark.parametrize("text", [
    "Ein Scammer hat mich angeschrieben.",
    "Jemand hat mit Face-Swap ein Video von mir gemacht.",
    "Beim Online-Spielen wurde ich beleidigt.",
])
def test_weitere_fachbegriffe_kein_name(modell, text):
    assert find_pii(text) == []
