import os
import time
from typing import Any, Dict, List, Optional
import jwt
import pytest
from fastapi.testclient import TestClient

os.environ.setdefault("ENVIRONMENT", "test")
os.environ.setdefault("SUPABASE_JWT_SECRET", "test-secret-key-for-unit-tests-only-32bytes")
os.environ.setdefault("SUPABASE_URL", "https://example.supabase.co")
os.environ.setdefault("SUPABASE_SERVICE_ROLE_KEY", "test-service-role-key")
os.environ.setdefault("ALLOWED_HR_EMAIL_DOMAINS", "jollyclamps.com")
os.environ.setdefault("REQUIRE_MFA", "false")
os.environ.setdefault("DEV_BOOTSTRAP_ENABLED", "true")
os.environ.setdefault("DEV_BOOTSTRAP_TOKEN", "dev-token-123")

from app.core import config as config_module  # noqa: E402
from app.core import supabase as supabase_module  # noqa: E402
from app.main import create_app  # noqa: E402


class FakeResponse:
    def __init__(self, data: List[dict], count: Optional[int] = None):
        self.data = data
        self.count = count if count is not None else len(data)


class FakeQueryBuilder:
    def __init__(self, db: Dict[str, List[dict]], table_name: str):
        self._db = db
        self._table = table_name
        self._op = "select"
        self._payload: Any = None
        self._filters: List[Any] = []
        self._limit: Optional[int] = None

    def select(self, *_args, **_kwargs):
        self._op = "select"
        return self

    def insert(self, payload):
        self._op = "insert"
        self._payload = payload
        return self

    def update(self, payload):
        self._op = "update"
        self._payload = payload
        return self

    def delete(self):
        self._op = "delete"
        return self

    def eq(self, col, val):
        self._filters.append(lambda row: row.get(col) == val)
        return self

    def neq(self, col, val):
        self._filters.append(lambda row: row.get(col) != val)
        return self

    def in_(self, col, vals):
        self._filters.append(lambda row: row.get(col) in vals)
        return self

    def gte(self, col, val):
        self._filters.append(lambda row: (row.get(col) or "") >= str(val))
        return self

    def is_(self, col, val):
        if val == "null":
            self._filters.append(lambda row: row.get(col) is None)
        return self

    def or_(self, expr: str):
        # Minimal parser for code.eq.X,name.ilike.Y / ilike.%term%
        parts = expr.split(",")

        def _match(row: dict) -> bool:
            for p in parts:
                segs = p.split(".", 2)
                if len(segs) != 3:
                    continue
                col, op, val = segs
                cell = str(row.get(col) or "")
                if op == "eq" and cell == val:
                    return True
                if op == "ilike":
                    needle = val.strip("%").lower()
                    if val.startswith("%") or val.endswith("%"):
                        if needle in cell.lower():
                            return True
                    elif cell.lower() == needle:
                        return True
            return False

        self._filters.append(_match)
        return self

    def order(self, *_args, **_kwargs):
        return self

    def limit(self, n: int):
        self._limit = n
        return self

    def execute(self) -> FakeResponse:
        rows = self._db.setdefault(self._table, [])
        if self._op == "insert":
            item = dict(self._payload)
            item.setdefault("id", f"{self._table}-{len(rows) + 1}")
            item.setdefault("created_at", "2026-12-17T06:00:00+00:00")
            item.setdefault("updated_at", "2026-12-17T06:00:00+00:00")
            rows.append(item)
            return FakeResponse([item], 1)

        matched = [r for r in rows if all(fn(r) for fn in self._filters)]

        if self._op == "update":
            updated = []
            for r in matched:
                r.update(self._payload)
                updated.append(dict(r))
            return FakeResponse(updated, len(updated))

        if self._op == "delete":
            self._db[self._table] = [r for r in rows if r not in matched]
            return FakeResponse(matched, len(matched))

        result = [dict(r) for r in matched]
        if self._limit is not None:
            result = result[: self._limit]
        return FakeResponse(result, len(matched))


class FakeSupabaseClient:
    def __init__(self, initial_db: Dict[str, List[dict]]):
        self.db = initial_db

    def table(self, name: str) -> FakeQueryBuilder:
        return FakeQueryBuilder(self.db, name)


def make_jwt(user_id: str, email: str, aal: str = "aal2") -> str:
    now = int(time.time())
    payload = {
        "sub": user_id,
        "email": email,
        "aud": "authenticated",
        "aal": aal,
        "iat": now,
        "exp": now + 3600,
    }
    return jwt.encode(payload, os.environ["SUPABASE_JWT_SECRET"], algorithm="HS256")


@pytest.fixture()
def fake_db() -> Dict[str, List[dict]]:
    return {
        "hr_users": [
            {
                "id": "admin-1",
                "email": "hr.admin@jollyclamps.com",
                "full_name": "Ananya Sharma",
                "employee_code": "JCPL-HR-001",
                "is_active": True,
                "mfa_enabled": True,
                "revoked_at": None,
                "roles": {
                    "id": "role-admin",
                    "code": "HR_ADMIN",
                    "name": "HR Administrator",
                    "role_permissions": [
                        {"permissions": {"code": "dashboard.view"}},
                        {"permissions": {"code": "departments.view"}},
                        {"permissions": {"code": "departments.manage"}},
                    ],
                },
            },
            {
                "id": "exec-1",
                "email": "hr.exec@jollyclamps.com",
                "full_name": "Rohan Verma",
                "employee_code": "JCPL-HR-002",
                "is_active": True,
                "mfa_enabled": True,
                "revoked_at": None,
                "roles": {
                    "id": "role-exec",
                    "code": "HR_EXECUTIVE",
                    "name": "HR Executive",
                    "role_permissions": [
                        {"permissions": {"code": "dashboard.view"}},
                        {"permissions": {"code": "departments.view"}},
                    ],
                },
            },
            {
                "id": "revoked-1",
                "email": "former.hr@jollyclamps.com",
                "full_name": "Former Employee",
                "employee_code": "JCPL-HR-099",
                "is_active": False,
                "mfa_enabled": True,
                "revoked_at": "2026-12-01T00:00:00+00:00",
                "roles": {
                    "id": "role-exec",
                    "code": "HR_EXECUTIVE",
                    "name": "HR Executive",
                    "role_permissions": [],
                },
            },
        ],
        "departments": [
            {
                "id": "dept-prod",
                "code": "PROD",
                "name": "Production",
                "description": "Clamp manufacturing and assembly",
                "is_active": True,
                "created_at": "2026-12-01T00:00:00+00:00",
                "updated_at": "2026-12-01T00:00:00+00:00",
            },
            {
                "id": "dept-unused",
                "code": "RD",
                "name": "R&D",
                "description": "Prototype lab",
                "is_active": True,
                "created_at": "2026-12-01T00:00:00+00:00",
                "updated_at": "2026-12-01T00:00:00+00:00",
            },
        ],
        "jobs": [
            {
                "id": "job-1",
                "job_code": "JCPL-JOB-2026-1001",
                "title": "CNC Setter",
                "designation": "Senior Setter",
                "department_id": "dept-prod",
                "status": "Open",
                "vacancies": 2,
                "work_location": "Pune Plant",
                "deleted_at": None,
            }
        ],
        "candidates": [],
        "applications": [],
        "interviews": [],
        "offers": [],
        "resume_parsing_jobs": [],
        "import_jobs": [],
        "audit_logs": [],
    }


@pytest.fixture()
def client(fake_db, monkeypatch):
    config_module.get_settings.cache_clear()
    fake_client = FakeSupabaseClient(fake_db)
    monkeypatch.setattr(supabase_module, "get_supabase_admin", lambda: fake_client)
    monkeypatch.setattr("app.core.security.get_supabase_admin", lambda: fake_client)
    monkeypatch.setattr("app.api.v1.auth.get_supabase_admin", lambda: fake_client)
    monkeypatch.setattr("app.api.v1.dashboard.get_supabase_admin", lambda: fake_client)
    monkeypatch.setattr("app.api.v1.departments.get_supabase_admin", lambda: fake_client)
    monkeypatch.setattr("app.services.audit_service.get_supabase_admin", lambda: fake_client)
    app = create_app()
    return TestClient(app)
