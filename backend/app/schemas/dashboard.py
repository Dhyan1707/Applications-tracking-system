from datetime import date, datetime, time
from typing import List, Optional
from pydantic import BaseModel


class DashboardMetrics(BaseModel):
    total_candidates: int
    active_job_openings: int
    total_applications: int
    new_applications: int
    shortlisted_candidates: int
    upcoming_interviews: int
    selected_candidates: int
    offers_released: int
    offers_accepted: int
    pending_resume_processing: int
    failed_import_tasks: int


class RecentActivityItem(BaseModel):
    id: str
    actor_email: Optional[str] = None
    action: str
    entity_type: str
    summary: str
    created_at: datetime


class UpcomingInterviewItem(BaseModel):
    id: str
    candidate_name: str
    job_title: str
    round_name: str
    interview_date: date
    interview_time: time
    interview_mode: str
    interviewer_name: str
    status: str


class RecentApplicationItem(BaseModel):
    id: str
    candidate_id: str
    candidate_name: str
    job_code: str
    job_title: str
    department_name: str
    status: str
    source: str
    applied_at: datetime


class DashboardSummaryResponse(BaseModel):
    metrics: DashboardMetrics
    recent_activities: List[RecentActivityItem]
    upcoming_interviews: List[UpcomingInterviewItem]
    recent_applications: List[RecentApplicationItem]
