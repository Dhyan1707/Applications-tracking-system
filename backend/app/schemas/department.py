from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, Field, field_validator


class DepartmentBase(BaseModel):
    code: str = Field(min_length=2, max_length=20, description="Uppercase department code e.g. PROD")
    name: str = Field(min_length=2, max_length=100)
    description: Optional[str] = Field(default=None, max_length=500)
    is_active: bool = True

    @field_validator("code")
    @classmethod
    def normalize_code(cls, v: str) -> str:
        cleaned = v.strip().upper()
        if not cleaned.replace("_", "").replace("-", "").isalnum():
            raise ValueError("Department code may only contain A-Z, 0-9, hyphens, and underscores.")
        return cleaned

    @field_validator("name")
    @classmethod
    def strip_name(cls, v: str) -> str:
        return v.strip()


class DepartmentCreate(DepartmentBase):
    pass


class DepartmentUpdate(BaseModel):
    code: Optional[str] = Field(default=None, min_length=2, max_length=20)
    name: Optional[str] = Field(default=None, min_length=2, max_length=100)
    description: Optional[str] = Field(default=None, max_length=500)
    is_active: Optional[bool] = None

    @field_validator("code")
    @classmethod
    def normalize_code(cls, v: Optional[str]) -> Optional[str]:
        if v is None:
            return None
        cleaned = v.strip().upper()
        if not cleaned.replace("_", "").replace("-", "").isalnum():
            raise ValueError("Department code may only contain A-Z, 0-9, hyphens, and underscores.")
        return cleaned


class AssociatedJobSummary(BaseModel):
    id: str
    job_code: str
    title: str
    designation: str
    status: str
    vacancies: int
    work_location: str


class DepartmentResponse(BaseModel):
    id: str
    code: str
    name: str
    description: Optional[str] = None
    is_active: bool
    job_count: int = 0
    open_job_count: int = 0
    created_at: datetime
    updated_at: datetime


class DepartmentDetailResponse(DepartmentResponse):
    jobs: List[AssociatedJobSummary] = []
