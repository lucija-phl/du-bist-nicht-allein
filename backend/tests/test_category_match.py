from app.services.category_match import find_existing, normalize, similar


def test_normalize():
    assert normalize("Doxxing") == normalize("doxing") == "doxing"
    assert normalize("Face-Swap") == normalize("face swap")
    assert normalize("Straße") == normalize("Strasse")


def test_similar():
    assert similar("Deepfake", "Deepfakes")
    assert similar("Belästigung", "Belaestigung") is False  # ae ist mehr als ein Tippfehler
    assert similar("Belästigung", "Belästigungg")
    assert not similar("Spam", "Scam")  # kurze Woerter nur bei genauem Treffer
    assert not similar("Hass", "")


def test_find_existing_prefers_approved_and_exact():
    rows = [(1, "Doxing-Test", False), (2, "Doxxing", True), (3, "doxing", False)]
    assert find_existing(rows, "doxing") == 2
    assert find_existing([(3, "doxing", False), (4, "Doxings", False)], "doxing") == 3
    assert find_existing(rows, "Smart-Home") is None
