from dataclasses import dataclass
from typing import List, Optional, Set
import jwt
from fastapi import Depends, HTTPException, Request, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from supabase import Client

from app.core.config import Settings, get_settings
from app.core.supabase import get_supabase_admin

bearer_scheme = HTTPBearer(auto_error=False)


@dataclass
class AuthenticatedHRUser:
    id: str
    email: str
    full_name: str
    employee_code: Optional[str]
    role_code: str
    role_name: str
    permissions: Set[str]
    aal: str
    is_active: bool
    mfa_enabled: bool


def _is_email_domain_allowed(email: str, allowed_domains: List[str]) -> bool:
    if not allowed_domains:
        return False
    if "@" not in email:
        return False
    domain = email.rsplit("@", 1)[1].strip().lower()
    return domain in allowed_domains


def decode_supabase_jwt(token: str, settings: Settings) -> dict:
    if not settings.SUPABASE_JWT_SECRET:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Authentication verifier is not configured.",
        )
    try:
        payload = jwt.decode(
            token,
            settings.SUPABASE_JWT_SECRET,
            algorithms=["HS256"],
            audience="authenticated",
            options={"require": ["exp", "sub"]},
        )
        return payload
    except jwt.ExpiredSignatureError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Session expired. Please sign in again.",
        )
    except jwt.InvalidTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication credentials.",
        )


def fetch_hr_user_record(supabase: Client, user_id: str) -> Optional[dict]:
    resp = (
        supabase.table("hr_users")
        .select(
            "id, email, full_name, employee_code, is_active, mfa_enabled, revoked_at, "
            "roles(id, code, name, role_permissions(permissions(code)))"
        )
        .eq("id", user_id)
        .limit(1)
        .execute()
    )
    if not resp.data:
        return None
    return resp.data[0]


async def get_current_hr_user(
    request: Request,
    credentials: Optional[HTTPAuthorizationCredentials] = Depends(bearer_scheme),
    settings: Settings = Depends(get_settings),
) -> AuthenticatedHRUser:
    if credentials is None or not credentials.credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication required. Private HR access only.",
        )

    payload = decode_supabase_jwt(credentials.credentials, settings)
    user_id = str(payload.get("sub", ""))
    token_email = str(payload.get("email", "")).strip().lower()
    aal = str(payload.get("aal", "aal1")).lower()

    if not user_id or not token_email:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Malformed authentication token.",
        )

    if not _is_email_domain_allowed(token_email, settings.allowed_domain_list):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Email domain is not on the authorized HR allowlist.",
        )

    if settings.REQUIRE_MFA and aal != "aal2":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Multi-factor authentication (MFA) verification is required.",
        )

    try:
        supabase = get_supabase_admin()
    except RuntimeError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        )

    record = fetch_hr_user_record(supabase, user_id)
    if not record:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="User is not provisioned as an authorized JCPL HR employee.",
        )

    if not record.get("is_active") or record.get("revoked_at") is not None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="HR account has been disabled or revoked.",
        )

    if record.get("email", "").lower() != token_email:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account email mismatch.",
        )

    role_obj = record.get("roles") or {}
    role_code = role_obj.get("code", "")
    role_name = role_obj.get("name", "")
    if role_code not in {"HR_ADMIN", "HR_EXECUTIVE"}:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Assigned role is not authorized.",
        )

    perms: Set[str] = set()
    for rp in role_obj.get("role_permissions") or []:
        p = rp.get("permissions") or {}
        if p.get("code"):
            perms.add(p["code"])

    hr_user = AuthenticatedHRUser(
        id=record["id"],
        email=record["email"],
        full_name=record["full_name"],
        employee_code=record.get("employee_code"),
        role_code=role_code,
        role_name=role_name,
        permissions=perms,
        aal=aal,
        is_active=bool(record["is_active"]),
        mfa_enabled=bool(record.get("mfa_enabled", False)),
    )
    request.state.hr_user = hr_user
    return hr_user


def require_hr_admin(
    current_user: AuthenticatedHRUser = Depends(get_current_hr_user),
) -> AuthenticatedHRUser:
    if current_user.role_code != "HR_ADMIN":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="HR Admin privileges are required for this operation.",
        )
    return current_user


def require_permission(permission_code: str):
    def _dependency(
        current_user: AuthenticatedHRUser = Depends(get_current_hr_user),
    ) -> AuthenticatedHRUser:
        if current_user.role_code == "HR_ADMIN":
            return current_user
        if permission_code not in current_user.permissions:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Missing required permission: {permission_code}",
            )
        return current_user

    return _dependency
