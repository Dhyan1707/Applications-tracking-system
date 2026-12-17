from datetime import datetime, timezone
from typing import Optional
from fastapi import APIRouter, Depends, Header, HTTPException, Request, status

from app.core.config import Settings, get_settings
from app.core.security import AuthenticatedHRUser, _is_email_domain_allowed, get_current_hr_user
from app.core.supabase import get_supabase_admin
from app.schemas.auth import AuthEventRequest, DevBootstrapRequest, HRUserProfileResponse
from app.schemas.common import MessageResponse
from app.services.audit_service import record_audit_event

router = APIRouter(prefix="/auth", tags=["auth"])


@router.get("/me", response_model=HRUserProfileResponse)
async def get_my_profile(
    current_user: AuthenticatedHRUser = Depends(get_current_hr_user),
) -> HRUserProfileResponse:
    supabase = get_supabase_admin()
    supabase.table("hr_users").update(
        {"last_login_at": datetime.now(timezone.utc).isoformat()}
    ).eq("id", current_user.id).execute()

    return HRUserProfileResponse(
        id=current_user.id,
        email=current_user.email,
        full_name=current_user.full_name,
        employee_code=current_user.employee_code,
        role_code=current_user.role_code,
        role_name=current_user.role_name,
        permissions=sorted(current_user.permissions),
        aal=current_user.aal,
        is_active=current_user.is_active,
        mfa_enabled=current_user.mfa_enabled,
    )


@router.post("/event", response_model=MessageResponse)
async def log_auth_event(
    payload: AuthEventRequest,
    request: Request,
    current_user: AuthenticatedHRUser = Depends(get_current_hr_user),
) -> MessageResponse:
    record_audit_event(
        action=f"AUTH_{payload.event.upper()}",
        entity_type="hr_user",
        entity_id=current_user.id,
        summary=f"HR user {current_user.email} triggered {payload.event}",
        user_id=current_user.id,
        actor_email=current_user.email,
        changes={"detail": payload.detail} if payload.detail else {},
        request=request,
    )
    return MessageResponse(message="Event recorded.")


@router.post("/dev-bootstrap", response_model=MessageResponse, status_code=status.HTTP_201_CREATED)
async def dev_bootstrap_first_admin(
    payload: DevBootstrapRequest,
    request: Request,
    x_dev_bootstrap_token: Optional[str] = Header(default=None),
    settings: Settings = Depends(get_settings),
) -> MessageResponse:
    """
    Development-only bootstrap for creating the very first HR_ADMIN account.
    Disabled unconditionally in production or when any hr_user already exists.
    """
    if settings.is_production or not settings.DEV_BOOTSTRAP_ENABLED:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Development bootstrap is disabled.",
        )

    if not settings.DEV_BOOTSTRAP_TOKEN or x_dev_bootstrap_token != settings.DEV_BOOTSTRAP_TOKEN:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid bootstrap token.",
        )

    normalized_email = payload.email.strip().lower()
    if not _is_email_domain_allowed(normalized_email, settings.allowed_domain_list):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Bootstrap email must belong to an allowed HR email domain.",
        )

    supabase = get_supabase_admin()
    existing_users = supabase.table("hr_users").select("id", count="exact").limit(1).execute()
    if (existing_users.count or 0) > 0 or existing_users.data:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Bootstrap already completed. Additional HR users must be invited by an HR Admin.",
        )

    role_resp = supabase.table("roles").select("id").eq("code", "HR_ADMIN").limit(1).execute()
    if not role_resp.data:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="HR_ADMIN role not found. Run database migrations first.",
        )
    admin_role_id = role_resp.data[0]["id"]

    created_auth = supabase.auth.admin.create_user(
        {
            "email": normalized_email,
            "password": payload.password,
            "email_confirm": True,
            "user_metadata": {"full_name": payload.full_name, "role": "HR_ADMIN"},
        }
    )
    user_id = created_auth.user.id

    supabase.table("hr_users").insert(
        {
            "id": user_id,
            "email": normalized_email,
            "full_name": payload.full_name,
            "employee_code": payload.employee_code,
            "role_id": admin_role_id,
            "is_active": True,
            "mfa_enabled": False,
        }
    ).execute()

    record_audit_event(
        action="DEV_BOOTSTRAP_ADMIN",
        entity_type="hr_user",
        entity_id=user_id,
        summary=f"Bootstrapped initial development HR_ADMIN ({normalized_email})",
        user_id=user_id,
        actor_email=normalized_email,
        request=request,
    )
    return MessageResponse(message=f"Initial HR Admin {normalized_email} created. Configure MFA after login.")
