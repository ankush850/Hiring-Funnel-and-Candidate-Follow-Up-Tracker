"""FastAPI application entry point serving API routes and the frontend dashboard."""

from contextlib import asynccontextmanager
from typing import Dict

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

from backend.config import FRONTEND_DIR
from backend.database import init_db
from backend.routers import analytics, candidates, followups, ml_routes


@asynccontextmanager
async def lifespan(_app: FastAPI):
    init_db()
    yield


app = FastAPI(
    title="Hiring Funnel & Candidate Follow-Up Tracker",
    description="Full-stack recruitment analytics, candidate follow-up tracker, and ML prediction API.",
    version="2.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(analytics.router)
app.include_router(candidates.router)
app.include_router(followups.router)
app.include_router(ml_routes.router)


@app.get("/api/health", tags=["System"])
def health_check() -> Dict[str, str]:
    return {"status": "ok", "service": "hiring-funnel-tracker"}


if FRONTEND_DIR.exists():
    app.mount("/static", StaticFiles(directory=str(FRONTEND_DIR)), name="static")

    @app.get("/", include_in_schema=False)
    def serve_dashboard():
        return FileResponse(FRONTEND_DIR / "index.html")
