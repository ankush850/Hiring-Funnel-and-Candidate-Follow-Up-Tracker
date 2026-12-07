"""Candidate Follow-Up Tracker endpoints and stalled-candidate auto-flagging."""

from datetime import date, datetime, timedelta, timezone
from typing import Any, Dict, List, Optional
from fastapi import APIRouter, HTTPException, Query

from backend.database import get_db
from backend.schemas import FollowUpCreate, FollowUpUpdate

router = APIRouter(prefix="/api/followups", tags=["Follow-Ups"])


@router.get("")
def list_followups(
    status: Optional[str] = Query(default=None),
    priority: Optional[str] = Query(default=None),
    recruiter: Optional[str] = Query(default=None),
) -> Dict[str, Any]:
    clauses: List[str] = []
    params: List[Any] = []
    if status:
        clauses.append("f.status = ?")
        params.append(status)
    if priority:
        clauses.append("f.priority = ?")
        params.append(priority)
    if recruiter:
        clauses.append("f.recruiter_assigned = ?")
        params.append(recruiter)

    where_sql = f"WHERE {' AND '.join(clauses)}" if clauses else ""

    with get_db() as conn:
        rows = conn.execute(
            f"""
            SELECT
                f.*,
                c.position_applied_for,
                c.status AS candidate_status,
                c.interview_status,
                c.application_source
            FROM follow_ups f
            JOIN candidates c ON c.candidate_id = f.candidate_id
            {where_sql}
            ORDER BY
                CASE f.status WHEN 'Pending' THEN 0 ELSE 1 END,
                CASE f.priority WHEN 'High' THEN 0 WHEN 'Medium' THEN 1 ELSE 2 END,
                f.due_date ASC;
            """,
            params,
        ).fetchall()

        summary = conn.execute(
            """
            SELECT
                COUNT(*) AS total,
                SUM(CASE WHEN status = 'Pending' THEN 1 ELSE 0 END) AS pending,
                SUM(CASE WHEN status = 'Completed' THEN 1 ELSE 0 END) AS completed,
                SUM(CASE WHEN status = 'Pending' AND priority = 'High' THEN 1 ELSE 0 END) AS high_priority_pending
            FROM follow_ups;
            """
        ).fetchone()

    return {"summary": dict(summary), "items": [dict(r) for r in rows]}


@router.post("", status_code=201)
def create_followup(payload: FollowUpCreate) -> Dict[str, Any]:
    with get_db() as conn:
        cand = conn.execute(
            "SELECT candidate_id FROM candidates WHERE candidate_id = ?;",
            (payload.candidate_id,),
        ).fetchone()
        if not cand:
            raise HTTPException(status_code=404, detail="Candidate ID not found.")

        cur = conn.execute(
            """
            INSERT INTO follow_ups (
                candidate_id, recruiter_assigned, follow_up_type,
                due_date, priority, status, notes
            ) VALUES (?, ?, ?, ?, ?, 'Pending', ?);
            """,
            (
                payload.candidate_id,
                payload.recruiter_assigned,
                payload.follow_up_type,
                payload.due_date,
                payload.priority,
                payload.notes,
            ),
        )
        row = conn.execute(
            """
            SELECT f.*, c.position_applied_for, c.status AS candidate_status
            FROM follow_ups f
            JOIN candidates c ON c.candidate_id = f.candidate_id
            WHERE f.id = ?;
            """,
            (cur.lastrowid,),
        ).fetchone()
    return dict(row)


@router.patch("/{followup_id}")
def update_followup(followup_id: int, payload: FollowUpUpdate) -> Dict[str, Any]:
    updates = payload.model_dump(exclude_none=True)
    if not updates:
        raise HTTPException(status_code=400, detail="No fields provided for update.")

    if updates.get("status") == "Completed":
        updates["completed_at"] = datetime.now(timezone.utc).isoformat()

    set_clause = ", ".join(f"{col} = ?" for col in updates.keys())
    values = list(updates.values()) + [followup_id]

    with get_db() as conn:
        existing = conn.execute(
            "SELECT id FROM follow_ups WHERE id = ?;", (followup_id,)
        ).fetchone()
        if not existing:
            raise HTTPException(status_code=404, detail="Follow-up not found.")

        conn.execute(f"UPDATE follow_ups SET {set_clause} WHERE id = ?;", values)
        updated = conn.execute(
            """
            SELECT f.*, c.position_applied_for, c.status AS candidate_status
            FROM follow_ups f
            JOIN candidates c ON c.candidate_id = f.candidate_id
            WHERE f.id = ?;
            """,
            (followup_id,),
        ).fetchone()
    return dict(updated)


@router.delete("/{followup_id}")
def delete_followup(followup_id: int) -> Dict[str, int]:
    with get_db() as conn:
        cur = conn.execute("DELETE FROM follow_ups WHERE id = ?;", (followup_id,))
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="Follow-up not found.")
    return {"deleted": followup_id}


@router.post("/auto-flag")
def auto_flag_stalled_candidates() -> Dict[str, Any]:
    """Create Pending follow-ups for shortlisted candidates without interview activity."""
    due = (date.today() + timedelta(days=2)).isoformat()
    with get_db() as conn:
        stalled = conn.execute(
            """
            SELECT c.candidate_id, c.recruiter_assigned, c.position_applied_for
            FROM candidates c
            WHERE c.nomination = 'Shortlisted'
              AND c.interview_status = 'Not Scheduled'
              AND c.status NOT IN ('Rejected', 'Withdrawn', 'Hired')
              AND NOT EXISTS (
                  SELECT 1 FROM follow_ups f
                  WHERE f.candidate_id = c.candidate_id
                    AND f.status = 'Pending'
              )
            LIMIT 15;
            """
        ).fetchall()

        rows = [
            (
                r["candidate_id"],
                r["recruiter_assigned"],
                "Interview Reminder",
                due,
                "High",
                "Pending",
                f"Auto-flagged: Shortlisted for {r['position_applied_for']} with no interview scheduled.",
            )
            for r in stalled
        ]
        if rows:
            conn.executemany(
                """
                INSERT INTO follow_ups (
                    candidate_id, recruiter_assigned, follow_up_type,
                    due_date, priority, status, notes
                ) VALUES (?, ?, ?, ?, ?, ?, ?);
                """,
                rows,
            )
    return {"created_count": len(rows), "due_date": due}
