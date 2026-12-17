from typing import List, Optional
from fastapi import HTTPException, Request, status
from supabase import Client

from app.core.security import AuthenticatedHRUser
from app.schemas.department import (
    AssociatedJobSummary,
    DepartmentCreate,
    DepartmentDetailResponse,
    DepartmentResponse,
    DepartmentUpdate,
)
from app.services.audit_service import record_audit_event


def _enrich_department(row: dict, job_rows: List[dict]) -> DepartmentResponse:
    dept_jobs = [j for j in job_rows if j.get("department_id") == row["id"] and not j.get("deleted_at")]
    open_jobs = [j for j in dept_jobs if j.get("status") == "Open"]
    return DepartmentResponse(
        id=row["id"],
        code=row["code"],
        name=row["name"],
        description=row.get("description"),
        is_active=bool(row.get("is_active", True)),
        job_count=len(dept_jobs),
        open_job_count=len(open_jobs),
        created_at=row["created_at"],
        updated_at=row["updated_at"],
    )


def list_departments(
    supabase: Client,
    *,
    search: Optional[str] = None,
    active_only: Optional[bool] = None,
) -> List[DepartmentResponse]:
    query = supabase.table("departments").select("*").order("name", desc=False)
    if active_only is not None:
        query = query.eq("is_active", active_only)
    if search:
        term = search.strip()
        if term:
            query = query.or_(f"name.ilike.%{term}%,code.ilike.%{term}%,description.ilike.%{term}%")

    dept_resp = query.execute()
    departments = dept_resp.data or []
    if not departments:
        return []

    jobs_resp = (
        supabase.table("jobs")
        .select("id, department_id, status, deleted_at")
        .is_("deleted_at", "null")
        .execute()
    )
    job_rows = jobs_resp.data or []
    return [_enrich_department(d, job_rows) for d in departments]


def get_department_detail(supabase: Client, department_id: str) -> DepartmentDetailResponse:
    dept_resp = (
        supabase.table("departments")
        .select("*")
        .eq("id", department_id)
        .limit(1)
        .execute()
    )
    if not dept_resp.data:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Department not found.",
        )
    row = dept_resp.data[0]
    jobs_resp = (
        supabase.table("jobs")
        .select("id, job_code, title, designation, status, vacancies, work_location, department_id, deleted_at")
        .eq("department_id", department_id)
        .is_("deleted_at", "null")
        .order("created_at", desc=True)
        .execute()
    )
    job_rows = jobs_resp.data or []
    base = _enrich_department(row, job_rows)
    return DepartmentDetailResponse(
        **base.model_dump(),
        jobs=[
            AssociatedJobSummary(
                id=j["id"],
                job_code=j["job_code"],
                title=j["title"],
                designation=j["designation"],
                status=j["status"],
                vacancies=j["vacancies"],
                work_location=j["work_location"],
            )
            for j in job_rows
        ],
    )


def create_department(
    supabase: Client,
    payload: DepartmentCreate,
    actor: AuthenticatedHRUser,
    request: Request,
) -> DepartmentResponse:
    existing = (
        supabase.table("departments")
        .select("id, code, name")
        .or_(f"code.eq.{payload.code},name.ilike.{payload.name}")
        .execute()
    )
    if existing.data:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A department with this code or name already exists.",
        )

    insert_data = {
        "code": payload.code,
        "name": payload.name,
        "description": payload.description,
        "is_active": payload.is_active,
        "created_by": actor.id,
        "updated_by": actor.id,
    }
    created = supabase.table("departments").insert(insert_data).execute()
    if not created.data:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to create department.",
        )
    row = created.data[0]
    record_audit_event(
        action="DEPARTMENT_CREATED",
        entity_type="department",
        entity_id=row["id"],
        summary=f"Created department {row['code']} ({row['name']})",
        user_id=actor.id,
        actor_email=actor.email,
        changes={"new": insert_data},
        request=request,
    )
    return _enrich_department(row, [])


def update_department(
    supabase: Client,
    department_id: str,
    payload: DepartmentUpdate,
    actor: AuthenticatedHRUser,
    request: Request,
) -> DepartmentResponse:
    current_resp = (
        supabase.table("departments").select("*").eq("id", department_id).limit(1).execute()
    )
    if not current_resp.data:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Department not found.",
        )
    current = current_resp.data[0]

    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        return get_department_detail(supabase, department_id)

    if "code" in updates or "name" in updates:
        check_code = updates.get("code", current["code"])
        check_name = updates.get("name", current["name"])
        conflict = (
            supabase.table("departments")
            .select("id")
            .neq("id", department_id)
            .or_(f"code.eq.{check_code},name.ilike.{check_name}")
            .execute()
        )
        if conflict.data:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Another department already uses this code or name.",
            )

    updates["updated_by"] = actor.id
    updated_resp = (
        supabase.table("departments").update(updates).eq("id", department_id).execute()
    )
    row = updated_resp.data[0]
    record_audit_event(
        action="DEPARTMENT_UPDATED",
        entity_type="department",
        entity_id=department_id,
        summary=f"Updated department {row['code']} ({row['name']})",
        user_id=actor.id,
        actor_email=actor.email,
        changes={"previous": {"name": current["name"], "code": current["code"], "is_active": current["is_active"]}, "updated": updates},
        request=request,
    )
    jobs_resp = (
        supabase.table("jobs")
        .select("id, department_id, status, deleted_at")
        .eq("department_id", department_id)
        .is_("deleted_at", "null")
        .execute()
    )
    return _enrich_department(row, jobs_resp.data or [])


def delete_department(
    supabase: Client,
    department_id: str,
    actor: AuthenticatedHRUser,
    request: Request,
) -> None:
    current_resp = (
        supabase.table("departments").select("*").eq("id", department_id).limit(1).execute()
    )
    if not current_resp.data:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Department not found.",
        )
    dept = current_resp.data[0]

    # Guard against accidental deletion when jobs exist
    linked_jobs = (
        supabase.table("jobs")
        .select("id", count="exact")
        .eq("department_id", department_id)
        .execute()
    )
    if (linked_jobs.count or 0) > 0 or (linked_jobs.data and len(linked_jobs.data) > 0):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cannot delete department with associated job openings. Deactivate the department instead.",
        )

    supabase.table("departments").delete().eq("id", department_id).execute()
    record_audit_event(
        action="DEPARTMENT_DELETED",
        entity_type="department",
        entity_id=department_id,
        summary=f"Deleted unused department {dept['code']} ({dept['name']})",
        user_id=actor.id,
        actor_email=actor.email,
        changes={"deleted": {"code": dept["code"], "name": dept["name"]}},
        request=request,
    )
