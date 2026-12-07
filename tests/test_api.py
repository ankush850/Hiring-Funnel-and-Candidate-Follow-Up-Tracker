"""Integration tests for FastAPI endpoints and SQLite persistence."""

import asyncio
import httpx

from backend.database import init_db
from backend.main import app


def _run(coro):
    return asyncio.run(coro)


def _client():
    init_db()
    transport = httpx.ASGITransport(app=app)
    return httpx.AsyncClient(transport=transport, base_url="http://testserver")


def test_health_and_dashboard():
    async def run():
        async with _client() as client:
            res = await client.get("/api/health")
            assert res.status_code == 200
            assert res.json()["status"] == "ok"

            page = await client.get("/")
            assert page.status_code == 200
            assert "Hiring Funnel" in page.text

    _run(run())


def test_analytics_endpoints():
    async def run():
        async with _client() as client:
            ov = (await client.get("/api/analytics/overview")).json()
            assert ov["total_applications"] >= 350
            assert ov["shortlisted"] >= 190
            assert ov["hired"] >= 35

            funnel = (await client.get("/api/analytics/funnel")).json()
            assert len(funnel["stages"]) == 4

            assert len((await client.get("/api/analytics/sources")).json()) == 8
            assert len((await client.get("/api/analytics/positions")).json()) == 15
            assert len((await client.get("/api/analytics/recruiters")).json()) == 7
            assert len((await client.get("/api/analytics/experience")).json()) >= 5
            assert len((await client.get("/api/analytics/salary")).json()) == 5

            quality = (await client.get("/api/analytics/quality")).json()
            assert quality["total_records"] >= 350

    _run(run())


def test_candidate_and_followup_lifecycle():
    async def run():
        async with _client() as client:
            cand_res = await client.post(
                "/api/candidates",
                json={
                    "application_date": "2026-07-01",
                    "position_applied_for": "Data Analyst",
                    "application_source": "LinkedIn",
                    "nationality": "Saudi",
                    "age": 28,
                    "years_of_experience": 4,
                    "expected_salary_sar": 9500,
                    "recruiter_assigned": "Reem Al-Harbi",
                },
            )
            assert cand_res.status_code == 201
            cid = cand_res.json()["candidate_id"]

            patch_res = await client.patch(
                f"/api/candidates/{cid}",
                json={"status": "Shortlisted", "nomination": "Shortlisted"},
            )
            assert patch_res.status_code == 200
            assert patch_res.json()["status"] == "Shortlisted"

            fu_res = await client.post(
                "/api/followups",
                json={
                    "candidate_id": cid,
                    "recruiter_assigned": "Reem Al-Harbi",
                    "follow_up_type": "Interview Reminder",
                    "due_date": "2026-07-05",
                    "priority": "High",
                    "notes": "Test follow-up",
                },
            )
            assert fu_res.status_code == 201
            fid = fu_res.json()["id"]

            fu_done = await client.patch(
                f"/api/followups/{fid}", json={"status": "Completed"}
            )
            assert fu_done.status_code == 200
            assert fu_done.json()["status"] == "Completed"

            await client.delete(f"/api/followups/{fid}")
            del_res = await client.delete(f"/api/candidates/{cid}")
            assert del_res.status_code == 200

    _run(run())


def test_ml_endpoints():
    async def run():
        async with _client() as client:
            pred = await client.post(
                "/api/ml/predict",
                json={
                    "position_applied_for": "Graphic Designer",
                    "application_source": "Job Fair",
                    "nationality": "Saudi",
                    "age": 27,
                    "years_of_experience": 3,
                    "expected_salary_sar": 7500,
                    "recruiter_assigned": "Layla Al-Otaibi",
                },
            )
            assert pred.status_code == 200
            assert "hire_percentage" in pred.json()

            scores = await client.get("/api/ml/candidate-scores?limit=5")
            assert scores.status_code == 200
            assert len(scores.json()) == 5

    _run(run())
