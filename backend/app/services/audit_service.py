from typing import Any, Dict, Optional
from fastapi import Request
from app.core.supabase import get_supabase_admin

REDACTED_KEYS = {
    "password",
    "secret",
    "token",
    "api_key",
    "access_token",
    "refresh_token",
    "service_role_key",
    "jwt",
    "resume_text",
    "raw_text",
}


def sanitize_audit_payload(data: Optional[Dict[str, Any]]) -> Dict[str, Any]:
    """Recursively redact secrets, tokens, passwords, and full resume bodies."""
    if not data:
        return {}
    sanitized: Dict[str, Any] = {}
    for key, value in data.items():
        lower_key = str(key).lower()
        if any(sensitive in lower_key for sensitive in REDACTED_KEYS):
            sanitized[key] = "[REDACTED]"
        elif isinstance(value, dict):
            sanitized[key] = sanitize_audit_payload(value)
        else:
            sanitized[key] = value
    return sanitized


def extract_client_ip(request: Optional[Request]) -> Optional[str]:
    if request is None:
        return None
    forwarded_for = request.headers.get("x-forwarded-for")
    if forwarded_for:
        return forwarded_for.split(",")[0].strip()
    return request.client.host if request.client else None


def record_audit_event(
    *,
    action: str,
    entity_type: str,
    summary: str,
    user_id: Optional[str] = None,
    actor_email: Optional[str] = None,
    entity_id: Optional[str] = None,
    changes: Optional[Dict[str, Any]] = None,
    request: Optional[Request] = None,
) -> None:
    """Writes an append-only audit record. Never fails silently without stderr visibility."""
    try:
        supabase = get_supabase_admin()
        payload = {
            "user_id": user_id,
            "actor_email": actor_email,
            "action": action,
            "entity_type": entity_type,
            "entity_id": str(entity_id) if entity_id else None,
            "summary": summary,
            "changes_sanitized": sanitize_audit_payload(changes),
            "ip_address": extract_client_ip(request),
            "user_agent": request.headers.get("user-agent") if request else None,
        }
        supabase.table("audit_logs").insert(payload).execute()
    except Exception as exc:
        # Log warning without exposing secrets; audit errors shouldn't crash health checks
        print(f"[AUDIT_WARNING] Failed to write audit log ({action}): {exc}")
