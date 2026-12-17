from typing import List, Optional
from pydantic import BaseModel, EmailStr, Field


class HRUserProfileResponse(BaseModel):
    id: str
    email: str
    full_name: str
    employee_code: Optional[str] = None
    role_code: str
    role_name: str
    permissions: List[str]
    aal: str
    is_active: bool
    mfa_enabled: bool


class DevBootstrapRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=12, max_length=128)
    full_name: str = Field(min_length=2, max_length=120)
    employee_code: str = Field(default="JCPL-HR-001", min_length=2, max_length=32)


class AuthEventRequest(BaseModel):
    event: str = Field(pattern="^(login_success|login_failed|logout|mfa_verified)$")
    email: Optional[str] = None
    detail: Optional[str] = None
