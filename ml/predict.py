"""Inference utilities for Hire & Shortlist probability predictions."""

import json
from typing import Any, Dict, List

import joblib
import pandas as pd

from backend.config import HIRE_MODEL_PATH, METRICS_PATH, SHORTLIST_MODEL_PATH
from ml.train import (
    CATEGORICAL_FEATURES,
    NUMERIC_FEATURES,
    add_engineered_features,
    train_models,
)

_hire_model = None
_shortlist_model = None


def _ensure_models_loaded() -> None:
    global _hire_model, _shortlist_model
    if not HIRE_MODEL_PATH.exists() or not SHORTLIST_MODEL_PATH.exists():
        train_models()
    if _hire_model is None:
        _hire_model = joblib.load(HIRE_MODEL_PATH)
    if _shortlist_model is None:
        _shortlist_model = joblib.load(SHORTLIST_MODEL_PATH)


def reload_models() -> Dict[str, Any]:
    """Retrain models on latest data and refresh in-memory model references."""
    global _hire_model, _shortlist_model
    report = train_models()
    _hire_model = joblib.load(HIRE_MODEL_PATH)
    _shortlist_model = joblib.load(SHORTLIST_MODEL_PATH)
    return report


def get_model_metrics() -> Dict[str, Any]:
    """Return saved training/evaluation metrics, training first if missing."""
    if not METRICS_PATH.exists():
        reload_models()
    return json.loads(METRICS_PATH.read_text(encoding="utf-8"))


def _recommend_action(hire_prob: float, shortlist_prob: float, salary: float, exp: int) -> tuple[str, str, List[str]]:
    if hire_prob >= 0.45:
        tier = "High Potential"
        action = "Fast-track for interview scheduling and assign high-priority follow-up."
    elif hire_prob >= 0.22:
        tier = "Medium Potential"
        action = "Shortlist for recruiter screening and verify salary expectations."
    else:
        tier = "Low Potential"
        action = "Keep in talent pool; review role fit or salary alignment before advancing."

    drivers: List[str] = []
    if shortlist_prob >= 0.60:
        drivers.append(f"Strong shortlist signal ({shortlist_prob * 100:.1f}%)")
    if exp >= 10:
        drivers.append(f"Senior experience profile ({exp} yrs)")
    elif exp <= 2:
        drivers.append(f"Early-career experience ({exp} yrs)")
    if salary <= 7000:
        drivers.append("Competitive expected salary band")
    elif salary >= 18000:
        drivers.append("High expected salary band (SAR 18K+)")
    if not drivers:
        drivers.append("Balanced profile across experience and salary")
    return tier, action, drivers


def predict_candidate(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Predict shortlist and hire probabilities for a single candidate profile."""
    _ensure_models_loaded()
    df = add_engineered_features(pd.DataFrame([payload]))
    X = df[CATEGORICAL_FEATURES + NUMERIC_FEATURES]

    hire_prob = float(_hire_model.predict_proba(X)[0, 1])
    shortlist_prob = float(_shortlist_model.predict_proba(X)[0, 1])

    tier, action, drivers = _recommend_action(
        hire_prob,
        shortlist_prob,
        float(payload["expected_salary_sar"]),
        int(payload["years_of_experience"]),
    )

    return {
        "hire_probability": round(hire_prob, 4),
        "hire_percentage": round(hire_prob * 100, 2),
        "shortlist_probability": round(shortlist_prob, 4),
        "shortlist_percentage": round(shortlist_prob * 100, 2),
        "potential_tier": tier,
        "recommended_action": action,
        "key_drivers": drivers,
    }


def batch_score_candidates(records: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """Score a batch of candidate records efficiently."""
    if not records:
        return []
    _ensure_models_loaded()
    df = add_engineered_features(pd.DataFrame(records))
    X = df[CATEGORICAL_FEATURES + NUMERIC_FEATURES]

    hire_probs = _hire_model.predict_proba(X)[:, 1]
    shortlist_probs = _shortlist_model.predict_proba(X)[:, 1]

    results = []
    for rec, h_prob, s_prob in zip(records, hire_probs, shortlist_probs):
        h_val = float(h_prob)
        s_val = float(s_prob)
        tier, action, _ = _recommend_action(
            h_val, s_val, float(rec["expected_salary_sar"]), int(rec["years_of_experience"])
        )
        results.append(
            {
                **rec,
                "hire_probability": round(h_val, 4),
                "hire_percentage": round(h_val * 100, 2),
                "shortlist_probability": round(s_val, 4),
                "shortlist_percentage": round(s_val * 100, 2),
                "potential_tier": tier,
                "recommended_action": action,
            }
        )
    return results
