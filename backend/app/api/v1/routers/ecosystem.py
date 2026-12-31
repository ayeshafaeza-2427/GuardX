from __future__ import annotations

from datetime import datetime, timedelta, timezone

import httpx
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.database import get_db
from app.core.security import get_current_user, require_roles
from app.models.entities import (
    CheckIn,
    CommunityIncident,
    DisasterAlert,
    EmergencyEvent,
    Journey,
    JourneyLocation,
    NotificationQueueItem,
    SafetyResource,
    User,
)
from app.services.notification_queue import evaluate_all_overdue_checkins, process_notification_queue
from app.services.risk_engine import haversine_km

settings = get_settings()
maps_router = APIRouter(prefix="/maps", tags=["Maps & Safety Resources"])
journeys_router = APIRouter(prefix="/journeys", tags=["Journey Tracking"])
alerts_router = APIRouter(prefix="/alerts", tags=["Weather & Disaster Alerts"])
analytics_router = APIRouter(prefix="/analytics", tags=["Analytics & Trends"])
queue_router = APIRouter(prefix="/notifications/queue", tags=["Notification Queue"])


# ── Maps & Safety Resources ───────────────────────────────────────────────────
class ResourceCreateRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=160)
    resource_type: str = Field(..., pattern="^(hospital|police|transit|shelter|guardian)$")
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    open_24x7: bool = True
    phone: str | None = None


@maps_router.get("/resources")
async def list_safety_resources(
    lat: float | None = Query(default=None, ge=-90, le=90),
    lng: float | None = Query(default=None, ge=-180, le=180),
    radius_km: float = Query(default=10.0, ge=0.2, le=100.0),
    db: Session = Depends(get_db),
) -> dict:
    rows = list(db.scalars(select(SafetyResource)).all())
    resources = []
    for r in rows:
        dist_m: int | None = None
        if lat is not None and lng is not None:
            d_km = haversine_km(lat, lng, r.latitude, r.longitude)
            if d_km > radius_km:
                continue
            dist_m = round(d_km * 1000)
        resources.append(
            {
                "id": r.id,
                "name": r.name,
                "type": r.resource_type,
                "latitude": r.latitude,
                "longitude": r.longitude,
                "open_24x7": r.open_24x7,
                "phone": r.phone,
                "distance_meters": dist_m,
            }
        )
    resources.sort(key=lambda x: x["distance_meters"] if x["distance_meters"] is not None else 999999)
    return {
        "source": "database" if resources else "empty-seed-available",
        "count": len(resources),
        "resources": resources,
        "map_tile_provider": "OpenStreetMap (Leaflet-compatible; no API key required)",
    }


@maps_router.post("/resources", status_code=status.HTTP_201_CREATED)
async def create_safety_resource(
    body: ResourceCreateRequest,
    _admin: User = Depends(require_roles({"admin"})),
    db: Session = Depends(get_db),
) -> dict:
    res = SafetyResource(
        name=body.name.strip(),
        resource_type=body.resource_type,
        latitude=body.latitude,
        longitude=body.longitude,
        open_24x7=body.open_24x7,
        phone=body.phone,
    )
    db.add(res)
    db.commit()
    db.refresh(res)
    return {"id": res.id, "name": res.name, "type": res.resource_type}


# ── Journey Tracking & Location Updates ───────────────────────────────────────
class JourneyStartRequest(BaseModel):
    origin_label: str = Field(default="Current Location", max_length=160)
    destination_label: str = Field(default="Destination", max_length=160)
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    destination_lat: float | None = Field(default=None, ge=-90, le=90)
    destination_lng: float | None = Field(default=None, ge=-180, le=180)
    expected_arrival_minutes: int | None = Field(default=None, ge=1, le=720)
    share_with_contacts: bool = False
    battery_percent: int | None = Field(default=None, ge=0, le=100)


class JourneyPingRequest(BaseModel):
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    accuracy_meters: float | None = Field(default=None, ge=0)
    battery_percent: int | None = Field(default=None, ge=0, le=100)


@maps_router.get("/geocode")
async def geocode_place(
    q: str = Query(..., min_length=2, max_length=200),
    limit: int = Query(default=5, ge=1, le=10),
) -> dict:
    """Free OpenStreetMap Nominatim geocoding proxy (no API key required)."""
    try:
        async with httpx.AsyncClient(timeout=7.0, headers={"User-Agent": "GuardXSafetyApp/4.0"}) as client:
            resp = await client.get(
                f"{settings.NOMINATIM_BASE_URL}/search",
                params={"q": q.strip(), "format": "json", "limit": limit},
            )
        if 200 <= resp.status_code < 300:
            rows = resp.json() if isinstance(resp.json(), list) else []
            return {
                "available": True,
                "source": "openstreetmap-nominatim",
                "results": [
                    {
                        "label": r.get("display_name", q),
                        "lat": float(r["lat"]),
                        "lng": float(r["lon"]),
                    }
                    for r in rows
                    if "lat" in r and "lon" in r
                ],
            }
    except Exception as exc:
        return {
            "available": False,
            "source": "nominatim-unavailable",
            "results": [],
            "message": f"Geocoding service unreachable ({type(exc).__name__}).",
        }
    return {"available": False, "source": "nominatim-unavailable", "results": []}


@journeys_router.post("", status_code=status.HTTP_201_CREATED)
async def start_journey(
    body: JourneyStartRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    now = datetime.now(timezone.utc)
    eta = now + timedelta(minutes=body.expected_arrival_minutes) if body.expected_arrival_minutes else None
    j = Journey(
        user_id=user.id,
        status="active",
        deviation_detected=False,
        origin_label=body.origin_label.strip(),
        destination_label=body.destination_label.strip(),
        destination_lat=body.destination_lat,
        destination_lng=body.destination_lng,
        expected_arrival_at=eta,
        share_with_contacts=body.share_with_contacts,
        last_battery_percent=body.battery_percent,
        started_at=now,
    )
    db.add(j)
    db.flush()
    if body.latitude is not None and body.longitude is not None:
        db.add(
            JourneyLocation(
                journey_id=j.id,
                latitude=body.latitude,
                longitude=body.longitude,
                battery_percent=body.battery_percent,
            )
        )
    db.commit()
    db.refresh(j)
    return {
        "id": j.id,
        "status": j.status,
        "deviation_detected": j.deviation_detected,
        "started_at": j.started_at.isoformat() if j.started_at else None,
        "expected_arrival_at": j.expected_arrival_at.isoformat() if j.expected_arrival_at else None,
        "origin_label": j.origin_label or body.origin_label,
        "destination_label": j.destination_label or body.destination_label,
        "destination_lat": j.destination_lat,
        "destination_lng": j.destination_lng,
        "share_with_contacts": j.share_with_contacts,
        "last_battery_percent": j.last_battery_percent,
    }


@journeys_router.get("")
async def list_journeys(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = list(
        db.scalars(select(Journey).where(Journey.user_id == user.id).order_by(Journey.created_at.desc()).limit(30)).all()
    )
    now = datetime.now(timezone.utc)
    out = []
    for j in rows:
        pts = list(
            db.scalars(
                select(JourneyLocation)
                .where(JourneyLocation.journey_id == j.id)
                .order_by(JourneyLocation.created_at.asc())
            ).all()
        )
        eta = j.expected_arrival_at
        if eta is not None and eta.tzinfo is None:
            eta = eta.replace(tzinfo=timezone.utc)
        is_overdue = j.status == "active" and eta is not None and eta <= now
        out.append(
            {
                "id": j.id,
                "status": j.status,
                "deviation_detected": j.deviation_detected,
                "origin_label": j.origin_label,
                "destination_label": j.destination_label,
                "destination_lat": j.destination_lat,
                "destination_lng": j.destination_lng,
                "expected_arrival_at": eta.isoformat() if eta else None,
                "is_overdue": is_overdue,
                "share_with_contacts": j.share_with_contacts,
                "last_battery_percent": j.last_battery_percent,
                "started_at": j.started_at.isoformat() if j.started_at else None,
                "completed_at": j.completed_at.isoformat() if j.completed_at else None,
                "points_count": len(pts),
                "last_point": {"lat": pts[-1].latitude, "lng": pts[-1].longitude} if pts else None,
            }
        )
    return out


@journeys_router.post("/{journey_id}/locations")
async def add_journey_location(
    journey_id: str,
    body: JourneyPingRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    j = db.get(Journey, journey_id)
    if j is None or j.user_id != user.id:
        raise HTTPException(status_code=404, detail="Journey not found.")
    if j.status != "active":
        raise HTTPException(status_code=400, detail="Journey is no longer active.")
    prev = db.scalar(
        select(JourneyLocation)
        .where(JourneyLocation.journey_id == j.id)
        .order_by(JourneyLocation.created_at.desc())
    )
    if prev is not None and haversine_km(prev.latitude, prev.longitude, body.latitude, body.longitude) > 1.5:
        j.deviation_detected = True
    if body.battery_percent is not None:
        j.last_battery_percent = body.battery_percent
    pt = JourneyLocation(
        journey_id=j.id,
        latitude=body.latitude,
        longitude=body.longitude,
        accuracy_meters=body.accuracy_meters,
        battery_percent=body.battery_percent,
    )
    db.add(pt)
    db.commit()
    return {
        "journey_id": j.id,
        "latitude": pt.latitude,
        "longitude": pt.longitude,
        "deviation_detected": j.deviation_detected,
        "battery_low": body.battery_percent is not None and body.battery_percent <= 15,
    }


@journeys_router.post("/{journey_id}/complete")
async def complete_journey(
    journey_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    j = db.get(Journey, journey_id)
    if j is None or j.user_id != user.id:
        raise HTTPException(status_code=404, detail="Journey not found.")
    j.status = "completed"
    j.completed_at = datetime.now(timezone.utc)
    db.commit()
    return {"id": j.id, "status": j.status, "completed_at": j.completed_at.isoformat()}


# ── Live Weather (Open-Meteo) & Disaster Alerts ───────────────────────────────
@alerts_router.get("/weather")
async def get_live_weather_advisory(
    lat: float | None = Query(default=None, ge=-90, le=90),
    lng: float | None = Query(default=None, ge=-180, le=180),
) -> dict:
    if lat is None or lng is None:
        return {
            "available": False,
            "source": "location-required",
            "severity": "info",
            "advisory": "Grant device location permission to load live local weather conditions.",
            "fetched_at": datetime.now(timezone.utc).isoformat(),
        }
    try:
        async with httpx.AsyncClient(timeout=6.0) as client:
            resp = await client.get(
                settings.OPEN_METEO_BASE_URL,
                params={
                    "latitude": lat,
                    "longitude": lng,
                    "current": "temperature_2m,precipitation,weather_code,wind_speed_10m",
                    "timezone": "auto",
                },
            )
        if 200 <= resp.status_code < 300:
            data = resp.json()
            curr = data.get("current", {})
            wind = float(curr.get("wind_speed_10m", 0) or 0)
            precip = float(curr.get("precipitation", 0) or 0)
            advisory = (
                "High wind advisory — avoid tree-lined unlit paths."
                if wind >= 40
                else "Active precipitation — allow extra travel time and watch slick walkways."
                if precip > 0.5
                else "No severe immediate weather thresholds detected."
            )
            severity = "warning" if (wind >= 40 or precip > 2.0) else "info"
            return {
                "available": True,
                "source": "open-meteo-live",
                "latitude": lat,
                "longitude": lng,
                "temperature_c": curr.get("temperature_2m"),
                "wind_speed_kmh": wind,
                "precipitation_mm": precip,
                "weather_code": curr.get("weather_code"),
                "severity": severity,
                "advisory": advisory,
                "fetched_at": datetime.now(timezone.utc).isoformat(),
            }
    except Exception as exc:
        return {
            "available": False,
            "source": "open-meteo-unavailable",
            "severity": "info",
            "advisory": f"Live weather service unavailable ({type(exc).__name__}). Monitor official local alerts.",
            "fetched_at": datetime.now(timezone.utc).isoformat(),
        }
    return {
        "available": False,
        "source": "open-meteo-unavailable",
        "severity": "info",
        "advisory": "Live weather feed returned an unexpected response.",
        "fetched_at": datetime.now(timezone.utc).isoformat(),
    }


@alerts_router.get("")
async def list_disaster_alerts(db: Session = Depends(get_db)) -> list[dict]:
    rows = list(
        db.scalars(
            select(DisasterAlert).where(DisasterAlert.is_active.is_(True)).order_by(DisasterAlert.created_at.desc())
        ).all()
    )
    return [
        {
            "id": a.id,
            "title": a.title,
            "region": a.region,
            "severity": a.severity,
            "summary": a.summary,
            "source": a.source,
            "created_at": a.created_at.isoformat(),
        }
        for a in rows
    ]


# ── Long-Term Safety Analytics & Trends ───────────────────────────────────────
@analytics_router.get("/trend")
async def get_safety_analytics_trend(
    days: int = Query(default=14, ge=7, le=90),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    now = datetime.now(timezone.utc)
    start = now - timedelta(days=days)

    incidents = list(
        db.scalars(select(CommunityIncident).where(CommunityIncident.created_at >= start)).all()
    )
    sos_events = list(
        db.scalars(
            select(EmergencyEvent).where(EmergencyEvent.user_id == user.id, EmergencyEvent.created_at >= start)
        ).all()
    )
    checkins = list(
        db.scalars(select(CheckIn).where(CheckIn.user_id == user.id, CheckIn.created_at >= start)).all()
    )
    journeys = list(
        db.scalars(select(Journey).where(Journey.user_id == user.id, Journey.created_at >= start)).all()
    )

    buckets: dict[str, dict] = {}
    for offset in range(days - 1, -1, -1):
        d = (now - timedelta(days=offset)).strftime("%Y-%m-%d")
        buckets[d] = {"date": d, "reports": 0, "sos_events": 0, "checkins": 0, "journeys": 0}

    for inc in incidents:
        k = inc.created_at.strftime("%Y-%m-%d")
        if k in buckets:
            buckets[k]["reports"] += 1
    for s in sos_events:
        k = s.created_at.strftime("%Y-%m-%d")
        if k in buckets:
            buckets[k]["sos_events"] += 1
    for c in checkins:
        k = c.created_at.strftime("%Y-%m-%d")
        if k in buckets:
            buckets[k]["checkins"] += 1
    for j in journeys:
        k = j.created_at.strftime("%Y-%m-%d")
        if k in buckets:
            buckets[k]["journeys"] += 1

    return {
        "source": "real-db-aggregation",
        "days": days,
        "summary": {
            "total_reports": len(incidents),
            "total_sos_events": len(sos_events),
            "total_checkins": len(checkins),
            "total_journeys": len(journeys),
        },
        "series": list(buckets.values()),
    }


# ── Notification Queue Management ─────────────────────────────────────────────
@queue_router.get("")
async def list_notification_queue(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    role = user.role.name if user.role else "user"
    stmt = select(NotificationQueueItem).order_by(NotificationQueueItem.created_at.desc()).limit(50)
    if role != "admin":
        stmt = stmt.where(NotificationQueueItem.user_id == user.id)
    rows = list(db.scalars(stmt).all())
    return [
        {
            "id": q.id,
            "event_ref": q.event_ref,
            "recipient_label": q.recipient_label,
            "channel": q.channel,
            "status": q.status,
            "attempts": q.attempts,
            "max_attempts": q.max_attempts,
            "last_error": q.last_error,
            "is_simulated_event": q.is_simulated_event,
            "created_at": q.created_at.isoformat(),
        }
        for q in rows
    ]


@queue_router.post("/run-worker")
async def trigger_worker_once(
    _admin: User = Depends(require_roles({"admin"})),
    db: Session = Depends(get_db),
) -> dict:
    chk = await evaluate_all_overdue_checkins(db, is_simulated=settings.NOTIFICATION_PROVIDER == "simulated")
    proc = await process_notification_queue(db)
    return {"checkins": chk, "queue": proc}
