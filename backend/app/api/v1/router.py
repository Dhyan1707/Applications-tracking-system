from fastapi import APIRouter, Depends

from app.core.rate_limit import enforce_rate_limit
from app.api.v1 import auth, dashboard, departments, health

api_router = APIRouter(dependencies=[Depends(enforce_rate_limit)])
api_router.include_router(health.router)
api_router.include_router(auth.router)
api_router.include_router(dashboard.router)
api_router.include_router(departments.router)
