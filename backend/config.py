"""Centralized configuration and path constants."""

from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
CSV_PATH = BASE_DIR / "recruitment-pipeline-tracking _O.csv"
DB_PATH = BASE_DIR / "recruitment_analytics.db"
FRONTEND_DIR = BASE_DIR / "frontend"
ML_DIR = BASE_DIR / "ml"
ARTIFACTS_DIR = ML_DIR / "artifacts"

HIRE_MODEL_PATH = ARTIFACTS_DIR / "hire_model.joblib"
SHORTLIST_MODEL_PATH = ARTIFACTS_DIR / "shortlist_model.joblib"
METRICS_PATH = ARTIFACTS_DIR / "metrics.json"

INTERVIEW_ACTIVITY_STATUSES = (
    "Scheduled",
    "Completed - Passed",
    "Completed - Failed",
    "Cancelled",
)

VALID_STATUSES = (
    "Applied",
    "Under Review",
    "Shortlisted",
    "Interview Scheduled",
    "Interviewed",
    "Offer Extended",
    "Hired",
    "Rejected",
    "Withdrawn",
)

VALID_NOMINATIONS = ("Shortlisted", "Not Shortlisted")

VALID_INTERVIEW_STATUSES = (
    "Not Scheduled",
    "Scheduled",
    "Completed - Passed",
    "Completed - Failed",
    "Cancelled",
)

VALID_FOLLOWUP_TYPES = (
    "Email",
    "Phone Call",
    "Interview Reminder",
    "Offer Follow-up",
    "Feedback Check-in",
)

VALID_PRIORITIES = ("High", "Medium", "Low")
VALID_FOLLOWUP_STATUSES = ("Pending", "Completed", "Cancelled")
