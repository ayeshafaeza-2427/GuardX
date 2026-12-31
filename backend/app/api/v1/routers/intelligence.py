from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.security import get_current_user, get_optional_user
from app.models.entities import AuditLog, EmergencyContact, SafetyDigitalTwin, User
from app.services.risk_engine import (
    build_digital_twin_recommendations,
    calculate_dynamic_risk_score,
    compare_safe_routes,
)

risk_router = APIRouter(prefix="/risk", tags=["AI Safety Score"])
twin_router = APIRouter(prefix="/digital-twin", tags=["Safety Digital Twin"])
routes_router = APIRouter(prefix="/routes", tags=["SafeRoute Planner"])


class DigitalTwinUpsertRequest(BaseModel):
    consent_granted: bool
    commute_mode: str = Field(default="walking", pattern="^(walking|transit|driving|cycling|mixed)$")
    typical_travel_window: str = Field(default="evening", pattern="^(morning|afternoon|evening|late_night|variable)$")
    travel_solo_frequency: str = Field(default="often", pattern="^(rarely|sometimes|often|daily)$")
    emergency_readiness_level: str = Field(default="moderate", pattern="^(basic|moderate|high)$")
    home_safe_zone_label: str | None = Field(default=None, max_length=160)
    preferred_safe_havens: list[str] = Field(default_factory=list)
    opted_in_factors: list[str] = Field(default_factory=list)
    notes: str | None = Field(default=None, max_length=1000)


class RouteCompareRequest(BaseModel):
    origin_label: str = Field(default="Origin", max_length=160)
    destination_label: str = Field(default="Destination", max_length=160)
    origin_lat: float = Field(..., ge=-90, le=90)
    origin_lng: float = Field(..., ge=-180, le=180)
    dest_lat: float = Field(..., ge=-90, le=90)
    dest_lng: float = Field(..., ge=-180, le=180)


@risk_router.get("/current")
async def get_current_risk(
    lat: float | None = Query(default=None, ge=-90, le=90),
    lng: float | None = Query(default=None, ge=-180, le=180),
    user: User | None = Depends(get_optional_user),
    db: Session = Depends(get_db),
) -> dict:
    return calculate_dynamic_risk_score(db, user=user, latitude=lat, longitude=lng)


@twin_router.get("")
async def get_digital_twin(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict | None:
    twin = db.scalar(select(SafetyDigitalTwin).where(SafetyDigitalTwin.user_id == user.id))
    if twin is None:
        return None
    contacts_count = len(list(db.scalars(select(EmergencyContact.id).where(EmergencyContact.user_id == user.id)).all()))
    return {
        "id": twin.id,
        "consent_granted": twin.consent_granted,
        "commute_mode": twin.commute_mode,
        "typical_travel_window": twin.typical_travel_window,
        "travel_solo_frequency": twin.travel_solo_frequency,
        "emergency_readiness_level": twin.emergency_readiness_level,
        "home_safe_zone_label": twin.home_safe_zone_label,
        "preferred_safe_havens": twin.preferred_safe_havens,
        "opted_in_factors": twin.opted_in_factors,
        "notes": twin.notes,
        "recommendations": build_digital_twin_recommendations(twin, contacts_count),
        "updated_at": twin.updated_at.isoformat(),
    }


@twin_router.put("")
async def upsert_digital_twin(
    body: DigitalTwinUpsertRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    if not body.consent_granted:
        raise HTTPException(
            status_code=400,
            detail="Explicit consent is required to store a personalized Safety Digital Twin profile.",
        )
    twin = db.scalar(select(SafetyDigitalTwin).where(SafetyDigitalTwin.user_id == user.id))
    if twin is None:
        twin = SafetyDigitalTwin(user_id=user.id)
        db.add(twin)

    twin.consent_granted = True
    twin.commute_mode = body.commute_mode
    twin.typical_travel_window = body.typical_travel_window
    twin.travel_solo_frequency = body.travel_solo_frequency
    twin.emergency_readiness_level = body.emergency_readiness_level
    twin.home_safe_zone_label = body.home_safe_zone_label
    twin.preferred_safe_havens = body.preferred_safe_havens
    twin.opted_in_factors = body.opted_in_factors
    twin.notes = body.notes

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="digital_twin.upsert",
            resource_type="safety_digital_twin",
            resource_id=user.id,
            details_json={"commute_mode": twin.commute_mode, "window": twin.typical_travel_window},
        )
    )
    db.commit()
    db.refresh(twin)
    return await get_digital_twin(user, db)  # type: ignore[return-value]


@twin_router.delete("")
async def delete_digital_twin(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    twin = db.scalar(select(SafetyDigitalTwin).where(SafetyDigitalTwin.user_id == user.id))
    if twin is None:
        return {"status": "not_found", "deleted": False}
    db.delete(twin)
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="digital_twin.delete",
            resource_type="safety_digital_twin",
            resource_id=user.id,
            details_json={},
        )
    )
    db.commit()
    return {"status": "deleted", "deleted": True}


@twin_router.get("/timeline")
async def get_digital_twin_timeline(
    lat: float | None = Query(default=None, ge=-90, le=90),
    lng: float | None = Query(default=None, ge=-180, le=180),
    user: User | None = Depends(get_optional_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    windows = [
        ("now", "Now", None),
        ("1400", "2:00 PM (Est.)", 14),
        ("2000", "8:00 PM (Est.)", 20),
        ("2330", "11:30 PM (Est.)", 23),
        ("0200", "2:00 AM (Est.)", 2),
    ]
    out = []
    for wid, label, hr in windows:
        res = calculate_dynamic_risk_score(db, user=user, latitude=lat, longitude=lng, hour_override=hr)
        out.append(
            {
                "id": wid,
                "time_label": label,
                "score": res["score"],
                "risk_level": res["risk_level"],
                "data_mode": res["data_mode"],
                "nearby_incident_count": res["nearby_incident_count"],
                "summary": res["recommendations"][0] if res["recommendations"] else "",
            }
        )
    return out


@routes_router.post("/compare")
async def compare_routes_post(
    body: RouteCompareRequest,
    db: Session = Depends(get_db),
) -> dict:
    return compare_safe_routes(
        db,
        origin_lat=body.origin_lat,
        origin_lng=body.origin_lng,
        dest_lat=body.dest_lat,
        dest_lng=body.dest_lng,
        origin_label=body.origin_label,
        dest_label=body.destination_label,
    )


@routes_router.get("/compare")
async def compare_routes_get(
    origin_lat: float = Query(..., ge=-90, le=90),
    origin_lng: float = Query(..., ge=-180, le=180),
    dest_lat: float = Query(..., ge=-90, le=90),
    dest_lng: float = Query(..., ge=-180, le=180),
    origin_label: str = Query(default="Origin"),
    dest_label: str = Query(default="Destination"),
    db: Session = Depends(get_db),
) -> dict:
    return compare_safe_routes(
        db,
        origin_lat=origin_lat,
        origin_lng=origin_lng,
        dest_lat=dest_lat,
        dest_lng=dest_lng,
        origin_label=origin_label,
        dest_label=dest_label,
    )
