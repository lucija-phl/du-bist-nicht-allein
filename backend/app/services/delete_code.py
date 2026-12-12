"""Loesch-Code: damit eine Person ihre Geschichte spaeter selbst loeschen kann (ohne Konto).

- Der Code wird beim Absenden zufaellig erzeugt und nur EINMAL an das Frontend geschickt.
- In der DB steht nur der SHA-256-Hash. Wer die DB sieht, kann damit nichts loeschen.
- 16 Zeichen aus 31 moeglichen = ueber 79 Bit Zufall: Ausprobieren ist aussichtslos,
  deshalb reicht ein schneller Hash (anders als bei selbst gewaehlten Passwoertern).
"""
import hashlib
import secrets

# 31 Zeichen, ohne leicht verwechselbare (0/O, 1/I/L)
ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
CODE_LENGTH = 16
GROUP = 4  # Anzeige in Vierergruppen: ABCD-EFGH-JKMN-PQRS


def generate() -> str:
    """Neuen Code erzeugen, z. B. "K7QX-M2PA-9RTE-HW4C"."""
    raw = "".join(secrets.choice(ALPHABET) for _ in range(CODE_LENGTH))
    return "-".join(raw[i:i + GROUP] for i in range(0, CODE_LENGTH, GROUP))


def normalize(code: str) -> str:
    """Eingabe vereinheitlichen: Gross-/Kleinschreibung, Leerzeichen und Bindestriche egal."""
    return "".join(ch for ch in code.upper() if ch.isalnum())


def hash_code(code: str) -> str:
    """SHA-256 des vereinheitlichten Codes (64 Hex-Zeichen, passt in story.delete_code_hash)."""
    return hashlib.sha256(normalize(code).encode("ascii", "ignore")).hexdigest()
