"""Unit tests for the ML training and prediction pipeline."""

from ml.predict import batch_score_candidates, get_model_metrics, predict_candidate


def test_model_metrics_structure():
    metrics = get_model_metrics()
    assert metrics["records_used"] >= 350
    assert "hire_model" in metrics
    assert "shortlist_model" in metrics
    assert 0.0 <= metrics["hire_model"]["accuracy"] <= 1.0
    assert len(metrics["hire_model"]["top_features"]) > 0


def test_predict_candidate_output():
    res = predict_candidate(
        {
            "position_applied_for": "Marketing Coordinator",
            "application_source": "Job Fair",
            "nationality": "Saudi",
            "age": 29,
            "years_of_experience": 5,
            "expected_salary_sar": 8500,
            "recruiter_assigned": "Reem Al-Harbi",
        }
    )
    assert 0.0 <= res["hire_probability"] <= 1.0
    assert 0.0 <= res["shortlist_probability"] <= 1.0
    assert res["potential_tier"] in ("High Potential", "Medium Potential", "Low Potential")
    assert isinstance(res["recommended_action"], str) and len(res["recommended_action"]) > 0


def test_batch_score_empty_and_nonempty():
    assert batch_score_candidates([]) == []
    scored = batch_score_candidates(
        [
            {
                "candidate_id": "CND9999",
                "position_applied_for": "Software Engineer",
                "application_source": "LinkedIn",
                "nationality": "Saudi",
                "age": 31,
                "years_of_experience": 7,
                "expected_salary_sar": 12000,
                "recruiter_assigned": "Omar Fahad",
            }
        ]
    )
    assert len(scored) == 1
    assert "hire_percentage" in scored[0]
