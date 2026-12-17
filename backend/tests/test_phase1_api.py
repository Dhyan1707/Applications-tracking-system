from tests.conftest import make_jwt
from app.core import config as config_module
from app.services.audit_service import sanitize_audit_payload


def test_health_endpoint_sets_security_headers(client):
    resp = client.get("/api/v1/health")
    assert resp.status_code == 200
    assert resp.json()["access_policy"] == "private_hr_only"
    assert "noindex" in resp.headers.get("X-Robots-Tag", "")
    assert resp.headers.get("X-Frame-Options") == "DENY"


def test_unauthenticated_access_rejected(client):
    assert client.get("/api/v1/dashboard/summary").status_code == 401
    assert client.get("/api/v1/departments").status_code == 401
    assert client.get("/api/v1/auth/me").status_code == 401


def test_revoked_hr_user_immediately_blocked(client):
    token = make_jwt("revoked-1", "former.hr@jollyclamps.com")
    resp = client.get("/api/v1/departments", headers={"Authorization": f"Bearer {token}"})
    assert resp.status_code == 403
    assert "disabled or revoked" in resp.json()["detail"].lower()


def test_non_allowlisted_domain_rejected(client):
    token = make_jwt("outsider-1", "candidate@gmail.com")
    resp = client.get("/api/v1/departments", headers={"Authorization": f"Bearer {token}"})
    assert resp.status_code == 403
    assert "allowlist" in resp.json()["detail"].lower()


def test_mfa_enforced_when_required(client, monkeypatch):
    monkeypatch.setenv("REQUIRE_MFA", "true")
    config_module.get_settings.cache_clear()
    token_aal1 = make_jwt("admin-1", "hr.admin@jollyclamps.com", aal="aal1")
    resp = client.get("/api/v1/departments", headers={"Authorization": f"Bearer {token_aal1}"})
    assert resp.status_code == 403
    assert "multi-factor" in resp.json()["detail"].lower()

    token_aal2 = make_jwt("admin-1", "hr.admin@jollyclamps.com", aal="aal2")
    resp_ok = client.get("/api/v1/departments", headers={"Authorization": f"Bearer {token_aal2}"})
    assert resp_ok.status_code == 200
    monkeypatch.setenv("REQUIRE_MFA", "false")
    config_module.get_settings.cache_clear()


def test_hr_executive_cannot_create_update_or_delete_departments(client):
    exec_token = make_jwt("exec-1", "hr.exec@jollyclamps.com")
    headers = {"Authorization": f"Bearer {exec_token}"}

    # Executive CAN view departments and dashboard
    assert client.get("/api/v1/departments", headers=headers).status_code == 200
    assert client.get("/api/v1/dashboard/summary", headers=headers).status_code == 200

    # Executive CANNOT mutate departments
    create_resp = client.post(
        "/api/v1/departments",
        json={"code": "TEST", "name": "Test Dept"},
        headers=headers,
    )
    assert create_resp.status_code == 403

    patch_resp = client.patch(
        "/api/v1/departments/dept-prod",
        json={"is_active": False},
        headers=headers,
    )
    assert patch_resp.status_code == 403

    del_resp = client.delete("/api/v1/departments/dept-unused", headers=headers)
    assert del_resp.status_code == 403


def test_hr_admin_department_lifecycle_and_delete_guard(client, fake_db):
    admin_token = make_jwt("admin-1", "hr.admin@jollyclamps.com")
    headers = {"Authorization": f"Bearer {admin_token}"}

    # Create
    create_resp = client.post(
        "/api/v1/departments",
        json={"code": "TOOL", "name": "Tool Room", "description": "Die and jig fabrication"},
        headers=headers,
    )
    assert create_resp.status_code == 201
    created = create_resp.json()
    assert created["code"] == "TOOL"

    # Search
    search_resp = client.get("/api/v1/departments?search=Tool", headers=headers)
    assert search_resp.status_code == 200
    assert any(d["code"] == "TOOL" for d in search_resp.json())

    # Cannot delete department with associated jobs (dept-prod has job-1)
    blocked_del = client.delete("/api/v1/departments/dept-prod", headers=headers)
    assert blocked_del.status_code == 409

    # Can delete unused department
    ok_del = client.delete("/api/v1/departments/dept-unused", headers=headers)
    assert ok_del.status_code == 200

    # Audit logs recorded
    actions = [log["action"] for log in fake_db["audit_logs"]]
    assert "DEPARTMENT_CREATED" in actions
    assert "DEPARTMENT_DELETED" in actions


def test_dev_bootstrap_blocked_in_production(client, monkeypatch):
    monkeypatch.setenv("ENVIRONMENT", "production")
    config_module.get_settings.cache_clear()
    resp = client.post(
        "/api/v1/auth/dev-bootstrap",
        json={
            "email": "admin@jollyclamps.com",
            "password": "StrongPassword123!",
            "full_name": "Admin User",
        },
        headers={"X-Dev-Bootstrap-Token": "dev-token-123"},
    )
    assert resp.status_code == 403
    monkeypatch.setenv("ENVIRONMENT", "test")
    config_module.get_settings.cache_clear()


def test_audit_payload_redacts_secrets():
    cleaned = sanitize_audit_payload(
        {
            "department": "Production",
            "password": "PlainTextPassword",
            "api_key": "sk-secret",
            "nested": {"access_token": "tok-123", "resume_text": "full private resume"},
        }
    )
    assert cleaned["department"] == "Production"
    assert cleaned["password"] == "[REDACTED]"
    assert cleaned["api_key"] == "[REDACTED]"
    assert cleaned["nested"]["access_token"] == "[REDACTED]"
    assert cleaned["nested"]["resume_text"] == "[REDACTED]"
