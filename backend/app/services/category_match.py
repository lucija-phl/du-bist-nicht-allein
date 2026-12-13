"""Eigene Kategorie mit vorhandenen Kategorien abgleichen.

"doxing", "Doxxing" und "DOXXING" sollen dieselbe Kategorie sein, ebenso "Face Swap" und
"Face-Swap" oder "Deepfake" und "Deepfakes". Dieselbe Regel steht im Frontend
(share-form.ts, normalizeCategory/similarCategory), damit das Formular schon beim Tippen
"gibt es schon" anzeigen kann.
"""
import re


def normalize(name: str) -> str:
    """Kleinschreibung, ß -> ss, nur Buchstaben und Ziffern, doppelte Buchstaben einfach."""
    s = re.sub(r"[^\w]|_", "", name.lower().replace("ß", "ss"))
    return re.sub(r"(.)\1+", r"\1", s)


def _distance(a: str, b: str) -> int:
    """Levenshtein-Abstand (Anzahl Tipp-Aenderungen)."""
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        cur = [i]
        for j, cb in enumerate(b, 1):
            cur.append(min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (ca != cb)))
        prev = cur
    return prev[-1]


def similar(a: str, b: str) -> bool:
    """Gleich nach normalize, oder bei laengeren Woertern (ab 5 Zeichen) ein Tippfehler Abstand."""
    na, nb = normalize(a), normalize(b)
    if not na or not nb:
        return False
    if na == nb:
        return True
    return min(len(na), len(nb)) >= 5 and _distance(na, nb) <= 1


def find_existing(rows: list[tuple[int, str, bool]], name: str) -> int | None:
    """id der passenden vorhandenen Kategorie (rows = id, name, approved) oder None.

    Freigegebene Kategorien gehen vor, genaue Treffer vor Tippfehler-Treffern.
    """
    hits = [r for r in rows if similar(r[1], name)]
    if not hits:
        return None
    hits.sort(key=lambda r: (not r[2], normalize(r[1]) != normalize(name)))
    return hits[0][0]
