"""Analytics endpoints mirroring the SQL pipeline metrics dynamically."""

from typing import Any, Dict, List
from fastapi import APIRouter

from backend.database import get_db

router = APIRouter(prefix="/api/analytics", tags=["Analytics"])

INTERVIEW_IN_CLAUSE = "('Scheduled', 'Completed - Passed', 'Completed - Failed', 'Cancelled')"


def _pct(num: int, den: int) -> float:
    return round((num * 100.0 / den), 2) if den else 0.0


@router.get("/overview")
def get_overview() -> Dict[str, Any]:
    with get_db() as conn:
        row = conn.execute(
            f"""
            SELECT
                COUNT(*) AS total_applications,
                COUNT(DISTINCT candidate_id) AS unique_candidates,
                COUNT(DISTINCT position_applied_for) AS total_positions,
                COUNT(DISTINCT application_source) AS total_sources,
                COUNT(DISTINCT recruiter_assigned) AS total_recruiters,
                SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
                SUM(CASE WHEN interview_status IN {INTERVIEW_IN_CLAUSE} THEN 1 ELSE 0 END) AS interview_activity,
                SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
                ROUND(AVG(expected_salary_sar), 2) AS avg_expected_salary,
                MIN(application_date) AS earliest_application,
                MAX(application_date) AS latest_application
            FROM candidates;
            """
        ).fetchone()

        pending_followups = conn.execute(
            "SELECT COUNT(*) FROM follow_ups WHERE status = 'Pending';"
        ).fetchone()[0]

        stalled_candidates = conn.execute(
            """
            SELECT COUNT(*) FROM candidates
            WHERE nomination = 'Shortlisted'
              AND interview_status = 'Not Scheduled'
              AND status NOT IN ('Rejected', 'Withdrawn', 'Hired');
            """
        ).fetchone()[0]

    total = row["total_applications"] or 0
    return {
        **dict(row),
        "hire_rate_percentage": _pct(row["hired"] or 0, total),
        "shortlist_rate_percentage": _pct(row["shortlisted"] or 0, total),
        "pending_followups": pending_followups,
        "stalled_candidates": stalled_candidates,
    }


@router.get("/funnel")
def get_funnel() -> Dict[str, Any]:
    with get_db() as conn:
        row = conn.execute(
            f"""
            SELECT
                COUNT(*) AS applications,
                SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
                SUM(CASE WHEN interview_status IN {INTERVIEW_IN_CLAUSE} THEN 1 ELSE 0 END) AS interview_activity,
                SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
            FROM candidates;
            """
        ).fetchone()
        status_dist = [
            dict(r)
            for r in conn.execute(
                """
                SELECT status, COUNT(*) AS count
                FROM candidates
                GROUP BY status
                ORDER BY count DESC;
                """
            ).fetchall()
        ]
        interview_dist = [
            dict(r)
            for r in conn.execute(
                """
                SELECT interview_status, COUNT(*) AS count,
                       SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
                FROM candidates
                GROUP BY interview_status
                ORDER BY count DESC;
                """
            ).fetchall()
        ]

    apps = row["applications"] or 0
    shortlisted = row["shortlisted"] or 0
    interviews = row["interview_activity"] or 0
    hired = row["hired"] or 0

    return {
        "stages": [
            {"stage": "Applications", "count": apps, "rate_of_total": 100.0},
            {"stage": "Shortlisted", "count": shortlisted, "rate_of_total": _pct(shortlisted, apps)},
            {"stage": "Interview Activity", "count": interviews, "rate_of_total": _pct(interviews, apps)},
            {"stage": "Hired", "count": hired, "rate_of_total": _pct(hired, apps)},
        ],
        "conversions": {
            "application_to_shortlist": _pct(shortlisted, apps),
            "shortlist_to_interview": _pct(interviews, shortlisted),
            "interview_to_hire": _pct(hired, interviews),
            "application_to_hire": _pct(hired, apps),
        },
        "drop_offs": {
            "application_to_shortlist": apps - shortlisted,
            "shortlist_to_interview": shortlisted - interviews,
            "interview_to_hire": interviews - hired,
        },
        "status_distribution": status_dist,
        "interview_distribution": interview_dist,
    }


def _group_breakdown(group_col: str) -> List[Dict[str, Any]]:
    with get_db() as conn:
        rows = conn.execute(
            f"""
            SELECT
                {group_col} AS name,
                COUNT(*) AS applications,
                SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
                SUM(CASE WHEN interview_status IN {INTERVIEW_IN_CLAUSE} THEN 1 ELSE 0 END) AS interviews,
                SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
                ROUND(AVG(expected_salary_sar), 2) AS avg_expected_salary
            FROM candidates
            GROUP BY {group_col}
            ORDER BY applications DESC, hired DESC;
            """
        ).fetchall()
    return [
        {
            **dict(r),
            "shortlist_rate": _pct(r["shortlisted"], r["applications"]),
            "hire_rate": _pct(r["hired"], r["applications"]),
        }
        for r in rows
    ]


@router.get("/sources")
def get_sources() -> List[Dict[str, Any]]:
    return _group_breakdown("application_source")


@router.get("/positions")
def get_positions() -> List[Dict[str, Any]]:
    return _group_breakdown("position_applied_for")


@router.get("/recruiters")
def get_recruiters() -> List[Dict[str, Any]]:
    return _group_breakdown("recruiter_assigned")


@router.get("/experience")
def get_experience_bands() -> List[Dict[str, Any]]:
    with get_db() as conn:
        rows = conn.execute(
            """
            SELECT
                CASE
                    WHEN years_of_experience BETWEEN 0 AND 2 THEN '0-2 years'
                    WHEN years_of_experience BETWEEN 3 AND 5 THEN '3-5 years'
                    WHEN years_of_experience BETWEEN 6 AND 10 THEN '6-10 years'
                    WHEN years_of_experience BETWEEN 11 AND 15 THEN '11-15 years'
                    WHEN years_of_experience BETWEEN 16 AND 20 THEN '16-20 years'
                    ELSE '21-25+ years'
                END AS band,
                MIN(years_of_experience) AS sort_key,
                COUNT(*) AS applications,
                SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
                SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
            FROM candidates
            GROUP BY band
            ORDER BY sort_key ASC;
            """
        ).fetchall()
    return [
        {
            "band": r["band"],
            "applications": r["applications"],
            "shortlisted": r["shortlisted"],
            "hired": r["hired"],
            "hire_rate": _pct(r["hired"], r["applications"]),
        }
        for r in rows
    ]


@router.get("/salary")
def get_salary_bands() -> List[Dict[str, Any]]:
    with get_db() as conn:
        rows = conn.execute(
            """
            SELECT
                CASE
                    WHEN expected_salary_sar < 5000 THEN 'Below 5K'
                    WHEN expected_salary_sar < 10000 THEN '5K-10K'
                    WHEN expected_salary_sar < 15000 THEN '10K-15K'
                    WHEN expected_salary_sar < 20000 THEN '15K-20K'
                    ELSE '20K+'
                END AS band,
                MIN(expected_salary_sar) AS sort_key,
                COUNT(*) AS applications,
                SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
                SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
            FROM candidates
            GROUP BY band
            ORDER BY sort_key ASC;
            """
        ).fetchall()
    return [
        {
            "band": r["band"],
            "applications": r["applications"],
            "shortlisted": r["shortlisted"],
            "hired": r["hired"],
            "hire_rate": _pct(r["hired"], r["applications"]),
        }
        for r in rows
    ]


@router.get("/quality")
def get_data_quality() -> Dict[str, Any]:
    with get_db() as conn:
        row = conn.execute(
            """
            SELECT
                COUNT(*) AS total_records,
                COUNT(DISTINCT candidate_id) AS unique_candidates,
                SUM(CASE WHEN age < 18 OR years_of_experience < 0 OR years_of_experience > age OR expected_salary_sar <= 0 THEN 1 ELSE 0 END) AS numeric_anomalies,
                SUM(CASE WHEN nomination = 'Not Shortlisted' AND interview_status <> 'Not Scheduled' THEN 1 ELSE 0 END) AS not_shortlisted_with_interview,
                SUM(CASE WHEN status = 'Hired' AND interview_status <> 'Completed - Passed' THEN 1 ELSE 0 END) AS hired_without_passed_interview
            FROM candidates;
            """
        ).fetchone()
    return dict(row)
