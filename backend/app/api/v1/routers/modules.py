from __future__ import annotations

from fastapi import APIRouter, WebSocket, WebSocketDisconnect

from app.schemas.common import ApiMeta, Envelope, ModuleStatusResponse
from app.services.ws_manager import ws_manager

maps_router = APIRouter(prefix="/maps", tags=["Maps & Safety Resources"])
journeys_router = APIRouter(prefix="/journeys", tags=["Journey Monitoring"])
alerts_router = APIRouter(prefix="/alerts", tags=["Notifications & Disaster Alerts"])
analytics_router = APIRouter(prefix="/analytics", tags=["Analytics & Preparedness"])
ws_router = APIRouter(prefix="/ws", tags=["WebSockets"])


def _stub(module: str, phase_ready: str, summary: str) -> Envelope[ModuleStatusResponse]:
    return Envelope(
        data=ModuleStatusResponse(
            module=module,
            status="foundation_ready",
            phase_ready=phase_ready,
            summary=summary,
        ),
        meta=ApiMeta(source="phase3-remaining-stub", simulated=True),
    )


@maps_router.get("/resources")
async def list_safety_resources() -> Envelope[ModuleStatusResponse]:
    return _stub("maps", "Phase 4", "External map tile & resource ingestion deferred to Phase 4.")


@journeys_router.get("")
async def list_journeys() -> Envelope[ModuleStatusResponse]:
    return _stub("journeys", "Phase 4", "Continuous GPS background journey daemon deferred to Phase 4.")


@alerts_router.get("")
async def list_alerts() -> Envelope[ModuleStatusResponse]:
    return _stub("alerts", "Phase 4", "External weather/disaster feed ingestion deferred to Phase 4.")


@analytics_router.get("/trend")
async def get_analytics_trend() -> Envelope[ModuleStatusResponse]:
    return _stub("analytics", "Phase 4", "Long-term analytics aggregation deferred to Phase 4.")


@ws_router.websocket("/safety/{channel_id}")
async def safety_websocket(websocket: WebSocket, channel_id: str) -> None:
    await ws_manager.connect(channel_id, websocket)
    await websocket.send_json(
        {
            "event": "connected",
            "channel": channel_id,
            "mode": "phase3-realtime",
            "message": "GuardX real-time channel active for SOS and live location events.",
        }
    )
    try:
        while True:
            msg = await websocket.receive_text()
            await websocket.send_json({"event": "ack", "channel": channel_id, "echo": msg})
    except WebSocketDisconnect:
        ws_manager.disconnect(channel_id, websocket)
        return
