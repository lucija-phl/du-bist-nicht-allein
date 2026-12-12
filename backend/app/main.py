# Startpunkt der App. Starten mit:  uvicorn app.main:app --reload
import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import CORS_ORIGINS
from app.db import close_pool, init_pool
from app.routers import health, options, stats, stories
from app.services import anonymize

# Log-Ausgaben im Terminal anzeigen (z. B. ob die DB-Verbindung geklappt hat)
logging.basicConfig(level=logging.INFO)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Code, der beim Start und beim Beenden der App laeuft."""
    init_pool()               # beim Start: Verbindungen zur DB oeffnen
    anonymize.load_model()    # spaCy-Modell einmal laden (dauert einige Sekunden)
    yield                     # hier laeuft die App
    close_pool()  # beim Beenden: Verbindungen schliessen


# Die App selbst; der Titel erscheint auch in der Doku unter /docs
app = FastAPI(title="du-bist-nicht-allein", lifespan=lifespan)

# CORS: erlaubt dem Frontend (anderer Port = andere "Adresse"), das Backend im Browser aufzurufen
app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type"],
)

# Endpunkte einbinden; neue Bereiche kommen spaeter genauso dazu
app.include_router(health.router)
app.include_router(options.router)
app.include_router(stories.router)
app.include_router(stats.router)
