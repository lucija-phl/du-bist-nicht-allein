# Startpunkt der App. Starten mit:  uvicorn app.main:app --reload
import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.db import close_pool, init_pool
from app.routers import health

# Log-Ausgaben im Terminal anzeigen (z. B. ob die DB-Verbindung geklappt hat)
logging.basicConfig(level=logging.INFO)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Code, der beim Start und beim Beenden der App laeuft."""
    init_pool()   # beim Start: Verbindungen zur DB oeffnen
    yield         # hier laeuft die App
    close_pool()  # beim Beenden: Verbindungen schliessen


# Die App selbst; der Titel erscheint auch in der Doku unter /docs
app = FastAPI(title="du-bist-nicht-allein", lifespan=lifespan)

# Endpunkte einbinden; neue Bereiche (z. B. Nutzer) kommen spaeter genauso dazu
app.include_router(health.router)
