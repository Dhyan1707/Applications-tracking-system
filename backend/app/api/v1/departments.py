from typing import List, Optional
from fastapi import APIRouter, Depends, Query, Request, status

from app.core.security import AuthenticatedHRUser, require_hr_admin, require_permission
from app.core.supabase import get_supabase_admin
from app.schemas.common import MessageResponse
from app.schemas.department import (
    DepartmentCreate,
    DepartmentDetailResponse,
    DepartmentResponse,
    DepartmentUpdate,
)
from app.services import department_service

router = APIRouter(prefix="/departments", tags=["departments"])


@router.get("", response_model=List[DepartmentResponse])
async def list_departments(
    search: Optional[str] = Query(default=None, max_length=100),
    active_only: Optional[bool] = Query(default=None),
    _current_user: AuthenticatedHRUser = Depends(require_permission("departments.view")),
) -> List[DepartmentResponse]:
    supabase = get_supabase_admin()
    return department_service.list_departments(supabase, search=search, active_only=active_only)


@router.get("/{department_id}", response_model=DepartmentDetailResponse)
async def get_department(
    department_id: str,
    _current_user: AuthenticatedHRUser = Depends(require_permission("departments.view")),
) -> DepartmentDetailResponse:
    supabase = get_supabase_admin()
    return department_service.get_department_detail(supabase, department_id)


@router.post("", response_model=DepartmentResponse, status_code=status.HTTP_201_CREATED)
async def create_department(
    payload: DepartmentCreate,
    request: Request,
    current_user: AuthenticatedHRUser = Depends(require_hr_admin),
) -> DepartmentResponse:
    supabase = get_supabase_admin()
    return department_service.create_department(supabase, payload, current_user, request)


@router.patch("/{department_id}", response_model=DepartmentResponse)
async def update_department(
    department_id: str,
    payload: DepartmentUpdate,
    request: Request,
    current_user: AuthenticatedHRUser = Depends(require_hr_admin),
) -> DepartmentResponse:
    supabase = get_supabase_admin()
    return department_service.update_department(supabase, department_id, payload, current_user, request)


@router.delete("/{department_id}", response_model=MessageResponse)
async def delete_department(
    department_id: str,
    request: Request,
    current_user: AuthenticatedHRUser = Depends(require_hr_admin),
) -> MessageResponse:
    supabase = get_supabase_admin()
    department_service.delete_department(supabase, department_id, current_user, request)
    return MessageResponse(message="Department deleted successfully.")
