"""Candidate pipeline CRUD and filtering endpoints."""

from typing import Any, Dict, List, Optional
from fastapi import APIRouter, HTTPException, Query

from backend.database import generate_next_candidate_id, get_db
from backend.schemas import CandidateCreate, CandidateUpdate

router = APIRouter(prefix="/api/candidates", tags=["Candidates"])


@router.get("/filters")
def get_filter_options() -> Dict[str, List[str]]:
    """Return distinct categorical values for UI filters and forms."""
    with get_db() as conn:
        def distinct(col: str) -> List[str]:
            rows = conn.execute(
                f"SELECT DISTINCT {col} FROM candidates ORDER BY {col} ASC;"
            ).fetchall()
            return [r[0] for r in rows if r[0]]

        return {
            "positions": distinct("position_applied_for"),
            "sources": distinct("application_source"),
            "recruiters": distinct("recruiter_assigned"),
            "statuses": distinct("status"),
            "nationalities": distinct("nationality"),
        }


@router.get("")
def list_candidates(
    search: Optional[str] = Query(default=None),
    status: Optional[str] = Query(default=None),
    source: Optional[str] = Query(default=None),
    position: Optional[str] = Query(default=None),
    recruiter: Optional[str] = Query(default=None),
    limit: int = Query(default=100, ge=1, le=500),
    offset: int = Query(default=0, ge=0),
) -> Dict[str, Any]:
    clauses: List[str] = []
    params: List[Any] = []

    if search:
        clauses.append(
            "(candidate_id LIKE ? OR position_applied_for LIKE ? OR recruiter_assigned LIKE ? OR nationality LIKE ?)"
        )
        like = f"%{search.strip()}%"
        params.extend([like, like, like, like])
    if status:
        clauses.append("status = ?")
        params.append(status)
    if source:
        clauses.append("application_source = ?")
        params.append(source)
    if position:
        clauses.append("position_applied_for = ?")
        params.append(position)
    if recruiter:
        clauses.append("recruiter_assigned = ?")
        params.append(recruiter)

    where_sql = f"WHERE {' AND '.join(clauses)}" if clauses else ""

    with get_db() as conn:
        total = conn.execute(
            f"SELECT COUNT(*) FROM candidates {where_sql};", params
        ).fetchone()[0]
        rows = conn.execute(
            f"""
            SELECT * FROM candidates
            {where_sql}
            ORDER BY application_date DESC, candidate_id DESC
            LIMIT ? OFFSET ?;
            """,
            [*params, limit, offset],
        ).fetchall()

    return {"total": total, "items": [dict(r) for r in rows]}


@router.post("", status_code=201)
def create_candidate(payload: CandidateCreate) -> Dict[str, Any]:
    if payload.years_of_experience > payload.age - 14:
        raise HTTPException(
            status_code=422,
            detail="years_of_experience cannot exceed age - 14.",
        )

    with get_db() as conn:
        candidate_id = generate_next_candidate_id(conn)
        conn.execute(
            """
            INSERT INTO candidates (
                candidate_id, application_date, position_applied_for,
                application_source, nationality, age, years_of_experience,
                expected_salary_sar, status, nomination, interview_status,
                recruiter_assigned
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
            """,
            (
                candidate_id,
                payload.application_date,
                payload.position_applied_for,
                payload.application_source,
                payload.nationality,
                payload.age,
                payload.years_of_experience,
                payload.expected_salary_sar,
                payload.status,
                payload.nomination,
                payload.interview_status,
                payload.recruiter_assigned,
            ),
        )
        row = conn.execute(
            "SELECT * FROM candidates WHERE candidate_id = ?;", (candidate_id,)
        ).fetchone()
    return dict(row)


@router.patch("/{candidate_id}")
def update_candidate(candidate_id: str, payload: CandidateUpdate) -> Dict[str, Any]:
    updates = payload.model_dump(exclude_none=True)
    if not updates:
        raise HTTPException(status_code=400, detail="No fields provided for update.")

    set_clause = ", ".join(f"{col} = ?" for col in updates.keys())
    values = list(updates.values()) + [candidate_id]

    with get_db() as conn:
        existing = conn.execute(
            "SELECT * FROM candidates WHERE candidate_id = ?;", (candidate_id,)
        ).fetchone()
        if not existing:
            raise HTTPException(status_code=404, detail="Candidate not found.")

        conn.execute(
            f"UPDATE candidates SET {set_clause} WHERE candidate_id = ?;", values
        )
        updated = conn.execute(
            "SELECT * FROM candidates WHERE candidate_id = ?;", (candidate_id,)
        ).fetchone()
    return dict(updated)


@router.delete("/{candidate_id}")
def delete_candidate(candidate_id: str) -> Dict[str, str]:
    with get_db() as conn:
        cur = conn.execute(
            "DELETE FROM candidates WHERE candidate_id = ?;", (candidate_id,)
        )
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="Candidate not found.")
    return {"deleted": candidate_id}
