from fastapi import APIRouter

from app.api.v1.routers.admin_ops import admin_router, responders_router
from app.api.v1.routers.auth import router as auth_router
from app.api.v1.routers.checkins import router as checkins_router
from app.api.v1.routers.contacts import router as contacts_router
from app.api.v1.routers.copilot import router as copilot_router
from app.api.v1.routers.ecosystem import (
    alerts_router,
    analytics_router,
    journeys_router,
    maps_router,
    queue_router,
)
from app.api.v1.routers.ecosystem_final import (
    ai_guide_router,
    demo_router,
    notifications_router,
)
from app.api.v1.routers.evidence import router as evidence_router
from app.api.v1.routers.family import router as family_router
from app.api.v1.routers.guardians import router as guardians_router
from app.api.v1.routers.incidents import router as incidents_router
from app.api.v1.routers.intelligence import risk_router, routes_router, twin_router
from app.api.v1.routers.locations import router as locations_router
from app.api.v1.routers.modules import ws_router
from app.api.v1.routers.sos import router as sos_router
from app.api.v1.routers.users import router as users_router

api_v1_router = APIRouter()

for r in [
    auth_router,
    users_router,
    contacts_router,
    sos_router,
    locations_router,
    incidents_router,
    risk_router,
    twin_router,
    routes_router,
    copilot_router,
    evidence_router,
    family_router,
    guardians_router,
    checkins_router,
    maps_router,
    journeys_router,
    alerts_router,
    analytics_router,
    queue_router,
    admin_router,
    responders_router,
    notifications_router,
    ai_guide_router,
    demo_router,
    ws_router,
]:
    api_v1_router.include_router(r)
