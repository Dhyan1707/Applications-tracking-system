from functools import lru_cache
from supabase import Client, create_client
from app.core.config import get_settings


@lru_cache
def get_supabase_admin() -> Client:
    """
    Returns a server-only Supabase client authenticated with the service_role key.
    Every endpoint must still perform explicit RBAC & allowlist checks in Python
    before using this client.
    """
    settings = get_settings()
    if not settings.SUPABASE_URL or not settings.SUPABASE_SERVICE_ROLE_KEY:
        raise RuntimeError(
            "Supabase server configuration missing (SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY)."
        )
    return create_client(settings.SUPABASE_URL, settings.SUPABASE_SERVICE_ROLE_KEY)
