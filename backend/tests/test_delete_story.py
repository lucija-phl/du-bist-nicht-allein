"""Test fuer POST /stories/delete: eigene Kategorien werden mitgeloescht.

Braucht eine Datenbank mit schema.sql und seed.sql. Laeuft nur, wenn TEST_DATABASE_URL
gesetzt ist, sonst wird er uebersprungen. Alles laeuft in einer Transaktion, die am Ende
zurueckgerollt wird: es bleiben keine Testdaten in der DB.

    TEST_DATABASE_URL="postgresql://..." python -m pytest tests/test_delete_story.py
"""
import os

import pytest

from app.models import DeleteRequest
from app.routers.stories import delete_story
from app.services import delete_code

URL = os.environ.get("TEST_DATABASE_URL")
pytestmark = pytest.mark.skipif(not URL, reason="TEST_DATABASE_URL nicht gesetzt")


@pytest.fixture
def conn():
    import psycopg2
    c = psycopg2.connect(URL)
    yield c
    c.rollback()  # Testdaten nie speichern
    c.close()


def _story(cur, code: str | None) -> int:
    cur.execute(
        "INSERT INTO story (text, delete_code_hash) VALUES (%s, %s) RETURNING id",
        ("Eine Testgeschichte mit genug Zeichen.", delete_code.hash_code(code) if code else None),
    )
    return cur.fetchone()[0]


def _category(cur, name: str, approved: bool) -> int:
    cur.execute(
        "INSERT INTO category (name, user_created, approved) VALUES (%s, true, %s) RETURNING id",
        (name, approved),
    )
    return cur.fetchone()[0]


def _link(cur, story_id: int, category_id: int) -> None:
    cur.execute("INSERT INTO story_category (story_id, category_id) VALUES (%s, %s)",
                (story_id, category_id))


def _exists(cur, category_id: int) -> bool:
    cur.execute("SELECT 1 FROM category WHERE id = %s", (category_id,))
    return cur.fetchone() is not None


def test_eigene_kategorien_beim_loeschen(conn):
    code = delete_code.generate()
    with conn.cursor() as cur:
        story = _story(cur, code)
        other = _story(cur, None)
        own_alone = _category(cur, "TEST nur diese Geschichte", approved=False)
        own_shared = _category(cur, "TEST auch andere Geschichte", approved=False)
        approved = _category(cur, "TEST freigegeben", approved=True)
        for cid in (own_alone, own_shared, approved):
            _link(cur, story, cid)
        _link(cur, other, own_shared)

    assert delete_story(DeleteRequest(delete_code=code), conn).deleted

    with conn.cursor() as cur:
        assert not _exists(cur, own_alone)   # nur von dieser Geschichte genutzt -> weg
        assert _exists(cur, own_shared)      # noch von einer anderen Geschichte genutzt
        assert _exists(cur, approved)        # freigegebene Kategorien bleiben immer
