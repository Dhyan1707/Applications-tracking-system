from datetime import date
from supabase import Client

from app.schemas.dashboard import (
    DashboardMetrics,
    DashboardSummaryResponse,
    RecentActivityItem,
    RecentApplicationItem,
    UpcomingInterviewItem,
)


def _safe_count(query_result) -> int:
    if query_result.count is not None:
        return int(query_result.count)
    return len(query_result.data or [])


def get_dashboard_summary(supabase: Client) -> DashboardSummaryResponse:
    today_iso = date.today().isoformat()

    total_candidates = _safe_count(
        supabase.table("candidates").select("id", count="exact").is_("deleted_at", "null").execute()
    )
    active_job_openings = _safe_count(
        supabase.table("jobs")
        .select("id", count="exact")
        .eq("status", "Open")
        .is_("deleted_at", "null")
        .execute()
    )
    total_applications = _safe_count(
        supabase.table("applications").select("id", count="exact").is_("deleted_at", "null").execute()
    )
    new_applications = _safe_count(
        supabase.table("applications")
        .select("id", count="exact")
        .eq("status", "Applied")
        .is_("deleted_at", "null")
        .execute()
    )
    shortlisted_candidates = _safe_count(
        supabase.table("applications")
        .select("id", count="exact")
        .eq("status", "Shortlisted")
        .is_("deleted_at", "null")
        .execute()
    )
    upcoming_interviews_count = _safe_count(
        supabase.table("interviews")
        .select("id", count="exact")
        .gte("interview_date", today_iso)
        .in_("status", ["Scheduled", "Rescheduled"])
        .execute()
    )
    selected_candidates = _safe_count(
        supabase.table("applications")
        .select("id", count="exact")
        .eq("status", "Selected")
        .is_("deleted_at", "null")
        .execute()
    )
    offers_released = _safe_count(
        supabase.table("offers").select("id", count="exact").eq("status", "Released").execute()
    )
    offers_accepted = _safe_count(
        supabase.table("offers").select("id", count="exact").eq("status", "Accepted").execute()
    )
    pending_resume_processing = _safe_count(
        supabase.table("resume_parsing_jobs")
        .select("id", count="exact")
        .in_("status", ["queued", "processing", "awaiting_verification"])
        .execute()
    )
    failed_import_tasks = _safe_count(
        supabase.table("import_jobs")
        .select("id", count="exact")
        .in_("status", ["failed", "completed_with_errors"])
        .execute()
    )

    # Recent HR activities
    activities_resp = (
        supabase.table("audit_logs")
        .select("id, actor_email, action, entity_type, summary, created_at")
        .order("created_at", desc=True)
        .limit(8)
        .execute()
    )
    recent_activities = [
        RecentActivityItem(
            id=row["id"],
            actor_email=row.get("actor_email"),
            action=row["action"],
            entity_type=row["entity_type"],
            summary=row["summary"],
            created_at=row["created_at"],
        )
        for row in (activities_resp.data or [])
    ]

    # Upcoming interviews
    interviews_resp = (
        supabase.table("interviews")
        .select(
            "id, round_name, interview_date, interview_time, interview_mode, interviewer_name, status, "
            "applications(candidates(full_name), jobs(title))"
        )
        .gte("interview_date", today_iso)
        .in_("status", ["Scheduled", "Rescheduled"])
        .order("interview_date", desc=False)
        .order("interview_time", desc=False)
        .limit(6)
        .execute()
    )
    upcoming_interviews = []
    for row in interviews_resp.data or []:
        app_obj = row.get("applications") or {}
        cand_obj = app_obj.get("candidates") or {}
        job_obj = app_obj.get("jobs") or {}
        upcoming_interviews.append(
            UpcomingInterviewItem(
                id=row["id"],
                candidate_name=cand_obj.get("full_name", "Unknown Candidate"),
                job_title=job_obj.get("title", "Unknown Role"),
                round_name=row["round_name"],
                interview_date=row["interview_date"],
                interview_time=row["interview_time"],
                interview_mode=row["interview_mode"],
                interviewer_name=row["interviewer_name"],
                status=row["status"],
            )
        )

    # Recent candidate applications
    apps_resp = (
        supabase.table("applications")
        .select(
            "id, candidate_id, status, source, applied_at, "
            "candidates(full_name), jobs(job_code, title, departments(name))"
        )
        .is_("deleted_at", "null")
        .order("applied_at", desc=True)
        .limit(8)
        .execute()
    )
    recent_applications = []
    for row in apps_resp.data or []:
        cand_obj = row.get("candidates") or {}
        job_obj = row.get("jobs") or {}
        dept_obj = job_obj.get("departments") or {}
        recent_applications.append(
            RecentApplicationItem(
                id=row["id"],
                candidate_id=row["candidate_id"],
                candidate_name=cand_obj.get("full_name", "Unknown Candidate"),
                job_code=job_obj.get("job_code", "-"),
                job_title=job_obj.get("title", "Unknown Job"),
                department_name=dept_obj.get("name", "-"),
                status=row["status"],
                source=row.get("source", "Manual Entry"),
                applied_at=row["applied_at"],
            )
        )

    return DashboardSummaryResponse(
        metrics=DashboardMetrics(
            total_candidates=total_candidates,
            active_job_openings=active_job_openings,
            total_applications=total_applications,
            new_applications=new_applications,
            shortlisted_candidates=shortlisted_candidates,
            upcoming_interviews=upcoming_interviews_count,
            selected_candidates=selected_candidates,
            offers_released=offers_released,
            offers_accepted=offers_accepted,
            pending_resume_processing=pending_resume_processing,
            failed_import_tasks=failed_import_tasks,
        ),
        recent_activities=recent_activities,
        upcoming_interviews=upcoming_interviews,
        recent_applications=recent_applications,
    )
