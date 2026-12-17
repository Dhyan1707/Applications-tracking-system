from fastapi import APIRouter, Depends

from app.core.security import AuthenticatedHRUser, require_permission
from app.core.supabase import get_supabase_admin
from app.schemas.dashboard import DashboardSummaryResponse
from app.services.dashboard_service import get_dashboard_summary

router = APIRouter(prefix="/dashboard", tags=["dashboard"])


@router.get("/summary", response_model=DashboardSummaryResponse)
async def dashboard_summary(
    _current_user: AuthenticatedHRUser = Depends(require_permission("dashboard.view")),
) -> DashboardSummaryResponse:
    supabase = get_supabase_admin()
    return get_dashboard_summary(supabase)
