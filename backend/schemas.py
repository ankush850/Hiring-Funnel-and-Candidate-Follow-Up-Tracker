"""Pydantic request and response schemas for the API."""

from typing import Optional
from pydantic import BaseModel, Field, field_validator

from backend.config import (
    VALID_FOLLOWUP_STATUSES,
    VALID_FOLLOWUP_TYPES,
    VALID_INTERVIEW_STATUSES,
    VALID_NOMINATIONS,
    VALID_PRIORITIES,
    VALID_STATUSES,
)


class CandidateCreate(BaseModel):
    application_date: str = Field(..., description="YYYY-MM-DD")
    position_applied_for: str = Field(..., min_length=2, max_length=100)
    application_source: str = Field(..., min_length=2, max_length=100)
    nationality: str = Field(..., min_length=2, max_length=100)
    age: int = Field(..., ge=18, le=75)
    years_of_experience: int = Field(..., ge=0, le=55)
    expected_salary_sar: float = Field(..., gt=0)
    status: str = Field(default="Applied")
    nomination: str = Field(default="Not Shortlisted")
    interview_status: str = Field(default="Not Scheduled")
    recruiter_assigned: str = Field(..., min_length=2, max_length=100)

    @field_validator("status")
    @classmethod
    def check_status(cls, v: str) -> str:
        if v not in VALID_STATUSES:
            raise ValueError(f"status must be one of {VALID_STATUSES}")
        return v

    @field_validator("nomination")
    @classmethod
    def check_nomination(cls, v: str) -> str:
        if v not in VALID_NOMINATIONS:
            raise ValueError(f"nomination must be one of {VALID_NOMINATIONS}")
        return v

    @field_validator("interview_status")
    @classmethod
    def check_interview_status(cls, v: str) -> str:
        if v not in VALID_INTERVIEW_STATUSES:
            raise ValueError(f"interview_status must be one of {VALID_INTERVIEW_STATUSES}")
        return v


class CandidateUpdate(BaseModel):
    status: Optional[str] = None
    nomination: Optional[str] = None
    interview_status: Optional[str] = None
    recruiter_assigned: Optional[str] = None
    expected_salary_sar: Optional[float] = Field(default=None, gt=0)

    @field_validator("status")
    @classmethod
    def check_status(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in VALID_STATUSES:
            raise ValueError(f"status must be one of {VALID_STATUSES}")
        return v

    @field_validator("nomination")
    @classmethod
    def check_nomination(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in VALID_NOMINATIONS:
            raise ValueError(f"nomination must be one of {VALID_NOMINATIONS}")
        return v

    @field_validator("interview_status")
    @classmethod
    def check_interview_status(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in VALID_INTERVIEW_STATUSES:
            raise ValueError(f"interview_status must be one of {VALID_INTERVIEW_STATUSES}")
        return v


class FollowUpCreate(BaseModel):
    candidate_id: str = Field(..., min_length=3, max_length=20)
    recruiter_assigned: str = Field(..., min_length=2, max_length=100)
    follow_up_type: str = Field(default="Email")
    due_date: str = Field(..., description="YYYY-MM-DD")
    priority: str = Field(default="Medium")
    notes: str = Field(default="", max_length=500)

    @field_validator("follow_up_type")
    @classmethod
    def check_type(cls, v: str) -> str:
        if v not in VALID_FOLLOWUP_TYPES:
            raise ValueError(f"follow_up_type must be one of {VALID_FOLLOWUP_TYPES}")
        return v

    @field_validator("priority")
    @classmethod
    def check_priority(cls, v: str) -> str:
        if v not in VALID_PRIORITIES:
            raise ValueError(f"priority must be one of {VALID_PRIORITIES}")
        return v


class FollowUpUpdate(BaseModel):
    status: Optional[str] = None
    priority: Optional[str] = None
    due_date: Optional[str] = None
    notes: Optional[str] = Field(default=None, max_length=500)

    @field_validator("status")
    @classmethod
    def check_status(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in VALID_FOLLOWUP_STATUSES:
            raise ValueError(f"status must be one of {VALID_FOLLOWUP_STATUSES}")
        return v

    @field_validator("priority")
    @classmethod
    def check_priority(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in VALID_PRIORITIES:
            raise ValueError(f"priority must be one of {VALID_PRIORITIES}")
        return v


class MLPredictRequest(BaseModel):
    position_applied_for: str
    application_source: str
    nationality: str = "Saudi"
    age: int = Field(..., ge=18, le=75)
    years_of_experience: int = Field(..., ge=0, le=55)
    expected_salary_sar: float = Field(..., gt=0)
    recruiter_assigned: str = "Reem Al-Harbi"
