"""Machine learning prediction, batch scoring, and model metrics endpoints."""

from typing import Any, Dict, List
from fastapi import APIRouter, Query

from backend.database import get_db
from backend.schemas import MLPredictRequest
from ml.predict import (
    batch_score_candidates,
    get_model_metrics,
    predict_candidate,
    reload_models,
)

router = APIRouter(prefix="/api/ml", tags=["Machine Learning"])


@router.get("/metrics")
def ml_metrics() -> Dict[str, Any]:
    """Return evaluation metrics and feature importances for both models."""
    return get_model_metrics()


@router.post("/predict")
def ml_predict(payload: MLPredictRequest) -> Dict[str, Any]:
    """Predict shortlist and hire probabilities for a candidate profile."""
    return predict_candidate(payload.model_dump())


@router.post("/retrain")
def ml_retrain() -> Dict[str, Any]:
    """Retrain the ML models using the latest SQLite candidate records."""
    return reload_models()


@router.get("/candidate-scores")
def ml_candidate_scores(
    only_active: bool = Query(default=True),
    limit: int = Query(default=25, ge=1, le=350),
) -> List[Dict[str, Any]]:
    """Score existing candidates in the pipeline and return top-ranked prospects."""
    where_sql = (
        "WHERE status NOT IN ('Hired', 'Rejected', 'Withdrawn')"
        if only_active
        else ""
    )
    with get_db() as conn:
        rows = conn.execute(
            f"""
            SELECT
                candidate_id, application_date, position_applied_for,
                application_source, nationality, age, years_of_experience,
                expected_salary_sar, status, nomination, interview_status,
                recruiter_assigned
            FROM candidates
            {where_sql};
            """
        ).fetchall()

    records = [dict(r) for r in rows]
    scored = batch_score_candidates(records)
    scored.sort(key=lambda item: item["hire_probability"], reverse=True)
    return scored[:limit]
