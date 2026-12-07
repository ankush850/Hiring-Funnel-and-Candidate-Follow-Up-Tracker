"""SQLite database initialization, CSV seeding, and connection helpers."""

import csv
import sqlite3
from contextlib import contextmanager
from datetime import date, timedelta
from pathlib import Path
from typing import Iterator

from backend.config import CSV_PATH, DB_PATH


def get_connection(db_path: Path = DB_PATH) -> sqlite3.Connection:
    """Open a SQLite connection configured with Row factory and foreign keys."""
    conn = sqlite3.connect(str(db_path), check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON;")
    return conn


@contextmanager
def get_db(db_path: Path = DB_PATH) -> Iterator[sqlite3.Connection]:
    """Context manager yielding a SQLite connection that commits or rolls back."""
    conn = get_connection(db_path)
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def init_db(db_path: Path = DB_PATH, csv_path: Path = CSV_PATH) -> None:
    """Create tables if needed and seed from CSV on first run."""
    with get_db(db_path) as conn:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS candidates (
                candidate_id TEXT PRIMARY KEY,
                application_date TEXT NOT NULL,
                position_applied_for TEXT NOT NULL,
                application_source TEXT NOT NULL,
                nationality TEXT NOT NULL,
                age INTEGER NOT NULL,
                years_of_experience INTEGER NOT NULL,
                expected_salary_sar REAL NOT NULL,
                status TEXT NOT NULL,
                nomination TEXT NOT NULL,
                interview_status TEXT NOT NULL,
                recruiter_assigned TEXT NOT NULL
            );
            """
        )

        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS follow_ups (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                candidate_id TEXT NOT NULL,
                recruiter_assigned TEXT NOT NULL,
                follow_up_type TEXT NOT NULL,
                due_date TEXT NOT NULL,
                priority TEXT NOT NULL DEFAULT 'Medium',
                status TEXT NOT NULL DEFAULT 'Pending',
                notes TEXT DEFAULT '',
                created_at TEXT NOT NULL DEFAULT (datetime('now')),
                completed_at TEXT,
                FOREIGN KEY (candidate_id) REFERENCES candidates(candidate_id) ON DELETE CASCADE
            );
            """
        )

        count = conn.execute("SELECT COUNT(*) FROM candidates;").fetchone()[0]
        if count == 0 and csv_path.exists():
            with csv_path.open("r", encoding="utf-8-sig", newline="") as f:
                reader = csv.DictReader(f)
                rows = [
                    (
                        r["candidate_id"].strip(),
                        r["application_date"].strip(),
                        r["position_applied_for"].strip(),
                        r["application_source"].strip(),
                        r["nationality"].strip(),
                        int(r["age"]),
                        int(r["years_of_experience"]),
                        float(r["expected_salary_sar"]),
                        r["status"].strip(),
                        r["nomination"].strip(),
                        r["interview_status"].strip(),
                        r["recruiter_assigned"].strip(),
                    )
                    for r in reader
                ]
            conn.executemany(
                """
                INSERT INTO candidates (
                    candidate_id, application_date, position_applied_for,
                    application_source, nationality, age, years_of_experience,
                    expected_salary_sar, status, nomination, interview_status,
                    recruiter_assigned
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
                """,
                rows,
            )

        followup_count = conn.execute("SELECT COUNT(*) FROM follow_ups;").fetchone()[0]
        if followup_count == 0:
            _seed_initial_followups(conn)


def _seed_initial_followups(conn: sqlite3.Connection) -> None:
    """Seed actionable follow-ups for shortlisted candidates awaiting interviews."""
    stalled = conn.execute(
        """
        SELECT candidate_id, recruiter_assigned, position_applied_for
        FROM candidates
        WHERE nomination = 'Shortlisted'
          AND interview_status = 'Not Scheduled'
          AND status NOT IN ('Rejected', 'Withdrawn', 'Hired')
        ORDER BY application_date DESC
        LIMIT 8;
        """
    ).fetchall()

    today = date.today()
    seed_rows = []
    for idx, row in enumerate(stalled):
        due = (today + timedelta(days=(idx % 5) - 1)).isoformat()
        priority = "High" if idx < 3 else "Medium"
        seed_rows.append(
            (
                row["candidate_id"],
                row["recruiter_assigned"],
                "Interview Reminder",
                due,
                priority,
                "Pending",
                f"Shortlisted for {row['position_applied_for']} — schedule initial interview.",
            )
        )

    if seed_rows:
        conn.executemany(
            """
            INSERT INTO follow_ups (
                candidate_id, recruiter_assigned, follow_up_type,
                due_date, priority, status, notes
            ) VALUES (?, ?, ?, ?, ?, ?, ?);
            """,
            seed_rows,
        )


def generate_next_candidate_id(conn: sqlite3.Connection) -> str:
    """Generate the next sequential CNDxxxx identifier."""
    row = conn.execute(
        """
        SELECT candidate_id FROM candidates
        WHERE candidate_id LIKE 'CND%'
        ORDER BY CAST(SUBSTR(candidate_id, 4) AS INTEGER) DESC
        LIMIT 1;
        """
    ).fetchone()
    if not row:
        return "CND0001"
    num_part = row["candidate_id"][3:]
    next_num = int(num_part) + 1 if num_part.isdigit() else 1
    return f"CND{next_num:04d}"
