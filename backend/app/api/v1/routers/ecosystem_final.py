from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.database import get_db
from app.core.security import get_current_user, hash_password
from app.models.entities import (
    AuditLog,
    CheckIn,
    CircleMember,
    CommunityIncident,
    EmergencyEvent,
    EvidenceRecord,
    InAppNotification,
    Journey,
    Profile,
    Role,
    SafetyCircle,
    SafetyPreference,
    User,
)

settings = get_settings()
notifications_router = APIRouter(prefix="/notifications", tags=["In-App Notifications"])
ai_guide_router = APIRouter(prefix="/ai", tags=["Emergency Assistance Guide"])
demo_router = APIRouter(prefix="/demo", tags=["Hackathon Demo Mode"])

CURATED_EMERGENCY_GUIDES: dict[str, dict] = {
    "feeling_unsafe": {
        "title": "Feeling Unsafe",
        "immediate_steps": [
            "Move toward a well-lit public space with people (store, metro station, café, or hospital lobby).",
            "Share your live journey link with a trusted Guardian in your Circle.",
            "Keep your phone charged and accessible; avoid wearing both headphones.",
        ],
        "emergency_numbers": {"IN": "112", "US": "911", "UK": "999", "EU": "112"},
        "disclaimer": "GuardX is not an emergency response service. Call local emergency services if in danger.",
    },
    "being_followed": {
        "title": "Being Followed",
        "immediate_steps": [
            "Do not go straight home. Cross the street or enter an open, staffed public venue.",
            "Call a trusted Guardian on speaker or use the GuardX Fake Call feature if helpful.",
            "If the threat escalates, call 112 (India) immediately and activate Hold-to-SOS.",
        ],
        "emergency_numbers": {"IN": "112", "US": "911", "UK": "999", "EU": "112"},
        "disclaimer": "GuardX is not an emergency response service. Call 112 for immediate danger.",
    },
    "medical_emergency": {
        "title": "Medical Emergency",
        "immediate_steps": [
            "Call local emergency medical services immediately (112 in India, 108 ambulance).",
            "Share your exact landmark or GPS coordinates with the dispatcher.",
            "Stay calm and follow instructions from qualified emergency medical personnel.",
        ],
        "emergency_numbers": {"IN": "112 / 108", "US": "911", "UK": "999", "EU": "112"},
        "disclaimer": "Curated general guidance only — not medical advice. Always follow trained medical responders.",
    },
    "road_accident": {
        "title": "Road Accident",
        "immediate_steps": [
            "Move yourself out of active traffic if safe to do so.",
            "Call 112 immediately and share your nearest landmark or road name.",
            "Avoid moving severely injured persons unless there is immediate fire or danger.",
        ],
        "emergency_numbers": {"IN": "112 / 1033", "US": "911", "UK": "999", "EU": "112"},
        "disclaimer": "Curated general guidance only. Contact emergency responders immediately.",
    },
    "harassment": {
        "title": "Harassment Incident",
        "immediate_steps": [
            "Create physical distance and move toward trusted bystanders, security staff, or transit personnel.",
            "If safe, save notes, time, and optional user-initiated evidence in the GuardX Evidence Vault.",
            "In India, you can call 112 or Women Helpline 181 / 1091 for support.",
        ],
        "emergency_numbers": {"IN": "112 / 181", "US": "911", "UK": "999", "EU": "112"},
        "disclaimer": "GuardX does not replace official police or legal reporting channels.",
    },
    "lost_stranded": {
        "title": "Lost or Stranded",
        "immediate_steps": [
            "Stay in a safe, visible, well-lit location rather than wandering into unfamiliar alleys.",
            "Enable low-power mode to conserve battery and share your last known location with a Guardian.",
            "Use verified public transit desks, station staff, or call 112 if unable to reach help.",
        ],
        "emergency_numbers": {"IN": "112", "US": "911", "UK": "999", "EU": "112"},
        "disclaimer": "GuardX is not a dispatch service.",
    },
    "natural_disaster": {
        "title": "Natural Disaster",
        "immediate_steps": [
            "Follow official government weather, flood, or evacuation broadcasts immediately.",
            "Avoid flooded underpasses, downed power lines, and unstable structures.",
            "Conserve battery and notify your Guardian Circle when you reach shelter.",
        ],
        "emergency_numbers": {"IN": "112 / 1070", "US": "911", "UK": "999", "EU": "112"},
        "disclaimer": "Always follow official disaster management directives.",
    },
    "general_emergency": {
        "title": "General Emergency",
        "immediate_steps": [
            "Prioritize moving to a safe location away from immediate danger.",
            "Call your local emergency number directly (112 in India).",
            "Alert your Guardian Circle with your location and last check-in status.",
        ],
        "emergency_numbers": {"IN": "112", "US": "911", "UK": "999", "EU": "112"},
        "disclaimer": "GuardX is a safety support tool, not an emergency responder service.",
    },
}


# ── In-App Notifications (Account-based, no SMS required) ─────────────────────
@notifications_router.get("")
async def list_in_app_notifications(
    limit: int = Query(default=40, ge=1, le=100),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = list(
        db.scalars(
            select(InAppNotification)
            .where(InAppNotification.user_id == user.id)
            .order_by(InAppNotification.created_at.desc())
            .limit(limit)
        ).all()
    )
    return [
        {
            "id": n.id,
            "category": n.category,
            "title": n.title,
            "body": n.body,
            "delivery_status": n.delivery_status,
            "is_read": n.is_read,
            "related_id": n.related_id,
            "is_demo": n.is_demo,
            "created_at": n.created_at.isoformat(),
        }
        for n in rows
    ]


@notifications_router.post("/{notification_id}/read")
async def mark_notification_read(
    notification_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    n = db.get(InAppNotification, notification_id)
    if n is None or n.user_id != user.id:
        raise HTTPException(status_code=404, detail="Notification not found.")
    n.is_read = True
    db.commit()
    return {"id": n.id, "is_read": True}


@notifications_router.post("/read-all")
async def mark_all_notifications_read(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    rows = list(
        db.scalars(
            select(InAppNotification).where(
                InAppNotification.user_id == user.id,
                InAppNotification.is_read.is_(False),
            )
        ).all()
    )
    for n in rows:
        n.is_read = True
    db.commit()
    return {"marked_read": len(rows)}


# ── Curated Deterministic Emergency Guidance (Offline/AI-fallback foundation) ──
@ai_guide_router.get("/emergency-guide")
async def get_emergency_guide(situation: str | None = Query(default=None)) -> dict:
    if situation:
        key = situation.strip().lower()
        guide = CURATED_EMERGENCY_GUIDES.get(key)
        if not guide:
            raise HTTPException(status_code=404, detail="Unknown situation category.")
        return {"source": "curated-static-guidance", "situation": key, **guide}
    return {
        "source": "curated-static-guidance",
        "disclaimer": "GuardX is not an emergency response service. Call 112 (India) for immediate danger.",
        "situations": [{"id": k, **v} for k, v in CURATED_EMERGENCY_GUIDES.items()],
    }


# ── Incident Report Export (Structured JSON + Text Summary) ───────────────────
@notifications_router.get("/export-sos/{event_id}")
async def export_incident_report(
    event_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    ev = db.get(EmergencyEvent, event_id)
    if ev is None or ev.user_id != user.id:
        raise HTTPException(status_code=404, detail="Emergency incident not found.")
    evidence = list(
        db.scalars(
            select(EvidenceRecord).where(
                EvidenceRecord.user_id == user.id,
                EvidenceRecord.event_id == ev.id,
            )
        ).all()
    )
    timeline = [
        {"event": "incident_created", "timestamp": ev.created_at.isoformat(), "detail": f"Mode: {ev.mode}"},
    ]
    if ev.cancelled_at:
        timeline.append({"event": "incident_cancelled", "timestamp": ev.cancelled_at.isoformat(), "detail": ev.resolution_notes or ""})
    if ev.resolved_at:
        timeline.append({"event": "incident_resolved", "timestamp": ev.resolved_at.isoformat(), "detail": ev.resolution_notes or ""})
    for item in evidence:
        timeline.append(
            {
                "event": "evidence_attached",
                "timestamp": item.created_at.isoformat(),
                "detail": f"{item.title} ({item.media_type}, SHA-256: {item.sha256_hash[:16]}...)",
            }
        )

    return {
        "incident_id": ev.id,
        "status": ev.status,
        "is_simulated": ev.is_simulated,
        "created_at": ev.created_at.isoformat(),
        "description": ev.trigger_notes or "No additional description provided.",
        "location": {
            "label": ev.location_label,
            "latitude": ev.latitude,
            "longitude": ev.longitude,
            "permission_granted": ev.location_permission_granted,
        },
        "evidence": [
            {
                "id": item.id,
                "title": item.title,
                "media_type": item.media_type,
                "size_bytes": item.size_bytes,
                "sha256_hash": item.sha256_hash,
                "is_encrypted": item.is_encrypted,
                "created_at": item.created_at.isoformat(),
            }
            for item in evidence
        ],
        "timeline": timeline,
        "disclaimer": (
            "Self-generated GuardX incident summary for personal record-keeping. "
            "GuardX does not claim legal admissibility or forensic certification."
        ),
    }


# ── Hackathon Demo Mode (STRICTLY disabled in production!) ────────────────────
DEMO_EMAIL = "demo.user@guardx.demo"
DEMO_GUARDIAN_EMAIL = "demo.guardian@guardx.demo"


def _assert_demo_allowed() -> None:
    if settings.GUARDX_ENV.lower() == "production":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Demo mode is disabled in production environments.",
        )


@demo_router.post("/seed")
async def seed_demo_scenario(db: Session = Depends(get_db)) -> dict:
    """Seeds an isolated synthetic hackathon demo scenario (dev/demo only)."""
    _assert_demo_allowed()
    user_role = db.scalar(select(Role).where(Role.name == "user"))
    if user_role is None:
        user_role = Role(name="user", description="GuardX user role")
        db.add(user_role)
        db.flush()

    demo_user = db.scalar(select(User).where(User.email == DEMO_EMAIL))
    if demo_user is None:
        demo_user = User(
            email=DEMO_EMAIL,
            password_hash=hash_password("GuardXDemo2026!"),
            is_active=True,
            is_verified=True,
            role_id=user_role.id,
        )
        db.add(demo_user)
        db.flush()
        db.add(Profile(user_id=demo_user.id, full_name="Demo Traveler (Synthetic)", preferred_language="en", safety_mode="solo"))
        db.add(SafetyPreference(user_id=demo_user.id, sos_hold_seconds=2, cancel_countdown_seconds=3))

    demo_guardian = db.scalar(select(User).where(User.email == DEMO_GUARDIAN_EMAIL))
    if demo_guardian is None:
        demo_guardian = User(
            email=DEMO_GUARDIAN_EMAIL,
            password_hash=hash_password("GuardXDemo2026!"),
            is_active=True,
            is_verified=True,
            role_id=user_role.id,
        )
        db.add(demo_guardian)
        db.flush()
        db.add(Profile(user_id=demo_guardian.id, full_name="Demo Guardian (Synthetic)", preferred_language="en", safety_mode="standard"))

    # Circle linking Demo Traveler & Demo Guardian
    circle = db.scalar(select(SafetyCircle).where(SafetyCircle.owner_id == demo_user.id, SafetyCircle.name == "Demo Guardian Circle"))
    if circle is None:
        circle = SafetyCircle(owner_id=demo_user.id, name="Demo Guardian Circle", circle_type="family")
        db.add(circle)
        db.flush()
        db.add(CircleMember(circle_id=circle.id, user_id=demo_user.id, member_role="owner", share_live_location=True))
        db.add(CircleMember(circle_id=circle.id, user_id=demo_guardian.id, member_role="member", share_live_location=False))

    # Synthetic community hazard (clearly labeled [DEMO])
    existing_inc = db.scalar(
        select(CommunityIncident).where(CommunityIncident.title == "[DEMO] Streetlight Outage Near Transit Plaza")
    )
    if existing_inc is None:
        db.add(
            CommunityIncident(
                reporter_id=demo_user.id,
                reporter_label="Synthetic Demo Account",
                title="[DEMO] Streetlight Outage Near Transit Plaza",
                location_label="Synthetic Demo Corridor",
                category="streetlight_outage",
                severity="Moderate",
                description="SIMULATED DEMO REPORT: Multiple lamps unlit along walkway segment for hackathon walkthrough.",
                verified_count=1,
                moderation_status="under_review",
            )
        )

    # Active demo journey & check-in
    now = datetime.now(timezone.utc)
    if db.scalar(select(Journey).where(Journey.user_id == demo_user.id)) is None:
        db.add(
            Journey(
                user_id=demo_user.id,
                status="active",
                deviation_detected=True,
                origin_label="[DEMO] Campus Library",
                destination_label="[DEMO] Hostel Gate B",
                expected_arrival_at=now + timedelta(minutes=20),
                share_with_contacts=True,
                started_at=now - timedelta(minutes=10),
            )
        )
    if db.scalar(select(CheckIn).where(CheckIn.user_id == demo_user.id)) is None:
        db.add(
            CheckIn(
                user_id=demo_user.id,
                title="[DEMO] Mid-Journey Safety Check-In",
                destination="[DEMO] Hostel Gate B",
                reminder_at=now + timedelta(minutes=5),
                grace_minutes=10,
                status="scheduled",
            )
        )

    # Simulated SOS & Guardian in-app notification
    demo_ev = db.scalar(select(EmergencyEvent).where(EmergencyEvent.user_id == demo_user.id))
    if demo_ev is None:
        demo_ev = EmergencyEvent(
            user_id=demo_user.id,
            mode="standard",
            status="active",
            is_simulated=True,
            location_permission_granted=False,
            location_label="SIMULATED DEMO — No real GPS collected",
            trigger_notes="SIMULATED DEMO SCENARIO for competition walkthrough.",
        )
        db.add(demo_ev)
        db.flush()
        db.add(
            InAppNotification(
                user_id=demo_guardian.id,
                category="sos_alert",
                title="[DEMO] Simulated SOS Alert",
                body="Synthetic demo alert from Demo Traveler. No real emergency occurred.",
                delivery_status="delivered",
                is_read=False,
                related_id=demo_ev.id,
                is_demo=True,
            )
        )

    db.add(
        AuditLog(
            actor_user_id=demo_user.id,
            action="demo.seed",
            resource_type="demo_scenario",
            resource_id="default",
            details_json={"synthetic": True},
        )
    )
    db.commit()
    return {
        "status": "seeded",
        "is_demo": True,
        "demo_user_email": DEMO_EMAIL,
        "demo_guardian_email": DEMO_GUARDIAN_EMAIL,
        "note": "Synthetic demo accounts & data created in isolation. Passwords documented in DEMO guide only.",
    }


@demo_router.post("/reset")
async def reset_demo_scenario(db: Session = Depends(get_db)) -> dict:
    """Removes synthetic demo accounts and related demo records (dev/demo only)."""
    _assert_demo_allowed()
    removed = 0
    for email in (DEMO_EMAIL, DEMO_GUARDIAN_EMAIL):
        u = db.scalar(select(User).where(User.email == email))
        if u is not None:
            db.delete(u)
            removed += 1
    demo_incs = list(
        db.scalars(select(CommunityIncident).where(CommunityIncident.title.ilike("[DEMO]%"))).all()
    )
    for inc in demo_incs:
        db.delete(inc)
    db.commit()
    return {"status": "reset", "demo_users_removed": removed, "demo_incidents_removed": len(demo_incs)}
