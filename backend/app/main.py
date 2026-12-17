from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1.router import api_router
from app.core.config import get_settings
from app.middleware.security_headers import SecurityHeadersMiddleware


def create_app() -> FastAPI:
    settings = get_settings()

    # Disable public OpenAPI documentation in production
    docs_url = None if settings.is_production else "/api/v1/docs"
    redoc_url = None if settings.is_production else "/api/v1/redoc"
    openapi_url = None if settings.is_production else "/api/v1/openapi.json"

    app = FastAPI(
        title=settings.APP_NAME,
        description=f"{settings.COMPANY_NAME} — Private Internal Recruitment Management API",
        version="0.1.0",
        docs_url=docs_url,
        redoc_url=redoc_url,
        openapi_url=openapi_url,
    )

    app.add_middleware(SecurityHeadersMiddleware)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=True,
        allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type", "X-Dev-Bootstrap-Token"],
    )

    app.include_router(api_router, prefix="/api/v1")
    return app


app = create_app()
