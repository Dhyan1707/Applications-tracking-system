from functools import lru_cache
from typing import List
from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Server-side application configuration. Never expose secrets to frontend."""

    model_config = SettingsConfigDict(
        env_file=(".env", "../.env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    ENVIRONMENT: str = "development"
    APP_NAME: str = "JCPL TalentHub"
    APP_TAGLINE: str = "Intelligent Recruitment. Simplified."
    COMPANY_NAME: str = "Jolly Clamps Private Limited"

    # Access & Auth Policy
    ALLOWED_HR_EMAIL_DOMAINS: str = "jollyclamps.com"
    REQUIRE_MFA: bool = False
    SESSION_TIMEOUT_MINUTES: int = 60

    # Development-only first-admin bootstrap (automatically blocked in production)
    DEV_BOOTSTRAP_ENABLED: bool = False
    DEV_BOOTSTRAP_TOKEN: str = ""

    # Supabase Server Credentials
    SUPABASE_URL: str = ""
    SUPABASE_ANON_KEY: str = ""
    SUPABASE_SERVICE_ROLE_KEY: str = ""
    SUPABASE_JWT_SECRET: str = ""
    DATABASE_URL: str = ""

    # Networking & Rate Limiting
    CORS_ORIGINS: str = "http://localhost:3000"
    RATE_LIMIT_PER_MINUTE: int = 120

    # File limits
    MAX_RESUME_UPLOAD_MB: int = 10
    MAX_BULK_RESUMES: int = 100

    # Redis / Celery
    REDIS_URL: str = "redis://localhost:6379/0"
    CELERY_BROKER_URL: str = "redis://localhost:6379/0"
    CELERY_RESULT_BACKEND: str = "redis://localhost:6379/1"

    # External Providers (Mock defaults)
    EMAIL_PROVIDER: str = "mock"
    WHATSAPP_PROVIDER: str = "mock"
    AI_PROVIDER: str = "disabled"
    NAUKRI_INTEGRATION_ENABLED: bool = False
    LINKEDIN_INTEGRATION_ENABLED: bool = False

    @property
    def is_production(self) -> bool:
        return self.ENVIRONMENT.strip().lower() == "production"

    @property
    def cors_origin_list(self) -> List[str]:
        return [o.strip() for o in self.CORS_ORIGINS.split(",") if o.strip()]

    @property
    def allowed_domain_list(self) -> List[str]:
        return [d.strip().lower() for d in self.ALLOWED_HR_EMAIL_DOMAINS.split(",") if d.strip()]

    @field_validator("ENVIRONMENT")
    @classmethod
    def validate_env(cls, v: str) -> str:
        allowed = {"development", "staging", "production", "test"}
        normalized = v.strip().lower()
        if normalized not in allowed:
            raise ValueError(f"ENVIRONMENT must be one of {allowed}")
        return normalized


@lru_cache
def get_settings() -> Settings:
    return Settings()
