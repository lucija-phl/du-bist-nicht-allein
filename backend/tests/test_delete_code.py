# Tests fuer den Loesch-Code (python -m pytest im Ordner backend/)
import re

from app.services.delete_code import ALPHABET, generate, hash_code, normalize


def test_format_vierergruppen():
    code = generate()
    assert re.fullmatch(r"[A-Z2-9]{4}(-[A-Z2-9]{4}){3}", code)
    # keine verwechselbaren Zeichen
    assert not set(code) & set("01OIL")


def test_codes_sind_verschieden():
    assert len({generate() for _ in range(1000)}) == 1000


def test_alphabet_ohne_doppelte():
    assert len(ALPHABET) == len(set(ALPHABET)) == 31


def test_hash_unabhaengig_von_schreibweise():
    code = "K7QX-M2PA-9RTE-HW4C"
    assert hash_code(code) == hash_code("k7qx m2pa 9rte hw4c") == hash_code(" K7QXM2PA9RTEHW4C ")
    assert normalize("k7qx-m2pa") == "K7QXM2PA"


def test_hash_ist_sha256_und_nicht_der_code():
    h = hash_code("K7QX-M2PA-9RTE-HW4C")
    assert re.fullmatch(r"[0-9a-f]{64}", h)
    assert "K7QX" not in h
    assert hash_code("K7QX-M2PA-9RTE-HW4D") != h
