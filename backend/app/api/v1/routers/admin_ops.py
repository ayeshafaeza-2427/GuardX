from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.security import require_roles
from app.models.entities import (
    AuditLog,
    CheckIn,
    CommunityIncident,
    EmergencyEvent,
    EvidenceRecord,
    Guardian,
    GuardianRequest,
    ResponseAssignment,
    User,
)

admin_router = APIRouter(prefix="/admin", tags=["Admin Command"])
responders_router = APIRouter(prefix="/responders", tags=["Emergency Responders"])


class ModerateIncidentRequest(BaseModel):
    moderation_status: str = Field(..., pattern="^(under_review|verified|resolved|flagged)$")


class VerifyGuardianRequest(BaseModel):
    kyc_status: str = Field(..., pattern="^(pending|approved|rejected)$")


class AssignResponderRequest(BaseModel):
    unit_code: str = Field(..., min_length=2, max_length=64)
    eta_seconds: int = Field(default=300, ge=30, le=7200)


# ── Admin Command Endpoints (role == "admin") ─────────────────────────────────
@admin_router.get("/stats")
async def get_admin_stats(
    _admin: User = Depends(require_roles({"admin"})),
    db: Session = Depends(get_db),
) -> dict:
    return {
        "total_users": db.scalar(select(func.count(User.id))) or 0,
        "active_sos_events": db.scalar(select(func.count(EmergencyEvent.id)).where(EmergencyEvent.status == "active")) or 0,
        "total_sos_events": db.scalar(select(func.count(EmergencyEvent.id))) or 0,
        "total_incidents": db.scalar(select(func.count(CommunityIncident.id))) or 0,
        "pending_incidents": db.scalar(
            select(func.count(CommunityIncident.id)).where(CommunityIncident.moderation_status == "under_review")
        )
        or 0,
        "total_guardians": db.scalar(select(func.count(Guardian.id))) or 0,
        "approved_guardians": db.scalar(select(func.count(Guardian.id)).where(Guardian.kyc_status == "approved")) or 0,
        "pending_guardians": db.scalar(select(func.count(Guardian.id)).where(Guardian.kyc_status == "pending")) or 0,
        "evidence_records": db.scalar(select(func.count(EvidenceRecord.id))) or 0,
        "missed_checkins": db.scalar(select(func.count(CheckIn.id)).where(CheckIn.status == "escalated")) or 0,
        "open_guardian_requests": db.scalar(
            select(func.count(GuardianRequest.id)).where(GuardianRequest.status == "open")
        )
        or 0,
    }


@admin_router.get("/moderation")
async def get_moderation_queue(
    _admin: User = Depends(require_roles({"admin"})),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = list(
        db.scalars(select(CommunityIncident).order_by(CommunityIncident.created_at.desc()).limit(50)).all()
    )
    return [
        {
            "id": i.id,
            "title": i.title,
            "category": i.category,
            "severity": i.severity,
            "location_label": i.location_label,
            "moderation_status": i.moderation_status,
            "verified_count": i.verified_count,
            "created_at": i.created_at.isoformat(),
        }
        for i in rows
    ]


@admin_router.patch("/incidents/{incident_id}/moderate")
async def moderate_incident(
    incident_id: str,
    body: ModerateIncidentRequest,
    admin: User = Depends(require_roles({"admin"})),
    db: Session = Depends(get_db),
) -> dict:
    inc = db.get(CommunityIncident, incident_id)
    if inc is None:
        raise HTTPException(status_code=404, detail="Incident report not found.")
    inc.moderation_status = body.moderation_status
    db.add(
        AuditLog(
            actor_user_id=admin.id,
            action="admin.incident.moderate",
            resource_type="community_incident",
            resource_id=inc.id,
            details_json={"moderation_status": body.moderation_status},
        )
    )
    db.commit()
    return {"id": inc.id, "moderation_status": inc.moderation_status}


@admin_router.get("/guardians")
async def list_guardians_admin(
    _admin: User = Depends(require_roles({"admin"})),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = list(db.scalars(select(Guardian).order_by(Guardian.created_at.desc())).all())
    out = []
    for g in rows:
        u = db.get(User, g.user_id)
        out.append(
            {
                "id": g.id,
                "user_id": g.user_id,
                "full_name": u.profile.full_name if (u and u.profile) else (u.email if u else "Guardian"),
                "email": u.email if u else "",
                "badge_code": g.badge_code,
                "kyc_status": g.kyc_status,
                "on_duty": g.on_duty,
                "radius_meters": g.radius_meters,
            }
        )
    return out


@admin_router.patch("/guardians/{guardian_id}/verify")
async def verify_guardian(
    guardian_id: str,
    body: VerifyGuardianRequest,
    admin: User = Depends(require_roles({"admin"})),
    db: Session = Depends(get_db),
) -> dict:
    g = db.get(Guardian, guardian_id)
    if g is None:
        raise HTTPException(status_code=404, detail="Guardian not found.")
    g.kyc_status = body.kyc_status
    if body.kyc_status != "approved":
        g.on_duty = False
    db.add(
        AuditLog(
            actor_user_id=admin.id,
            action="admin.guardian.verify",
            resource_type="guardian",
            resource_id=g.id,
            details_json={"kyc_status": body.kyc_status},
        )
    )
    db.commit()
    return {"id": g.id, "badge_code": g.badge_code, "kyc_status": g.kyc_status, "on_duty": g.on_duty}


@admin_router.get("/audit-logs")
async def list_audit_logs(
    _admin: User = Depends(require_roles({"admin"})),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = list(db.scalars(select(AuditLog).order_by(AuditLog.created_at.desc()).limit(100)).all())
    return [
        {
            "id": a.id,
            "actor_user_id": a.actor_user_id,
            "action": a.action,
            "resource_type": a.resource_type,
            "resource_id": a.resource_id,
            "details": a.details_json,
            "created_at": a.created_at.isoformat(),
        }
        for a in rows
    ]


# ── Responder Ops Endpoints (role in {"responder", "admin"}) ──────────────────
@responders_router.get("/queue")
async def get_responder_queue(
    _responder: User = Depends(require_roles({"responder", "admin"})),
    db: Session = Depends(get_db),
) -> list[dict]:
    events = list(
        db.scalars(
            select(EmergencyEvent).order_by(EmergencyEvent.created_at.desc()).limit(50)
        ).all()
    )
    out = []
    for e in events:
        subj = db.get(User, e.user_id)
        assignment = db.scalar(
            select(ResponseAssignment)
            .where(ResponseAssignment.event_id == e.id)
            .order_by(ResponseAssignment.created_at.desc())
        )
        out.append(
            {
                "id": e.id,
                "mode": e.mode,
                "status": e.status,
                "is_simulated": e.is_simulated,
                "subject_name": subj.profile.full_name if (subj and subj.profile) else "Member",
                "location_label": e.location_label or "Unknown",
                "latitude": e.latitude,
                "longitude": e.longitude,
                "assigned_unit": assignment.unit_code if assignment else None,
                "eta_seconds": assignment.eta_seconds if assignment else None,
                "notice": "Internal GuardX responder queue only — does not dispatch municipal 911/EMS.",
                "created_at": e.created_at.isoformat(),
            }
        )
    return out


@responders_router.post("/events/{event_id}/assign")
async def assign_unit(
    event_id: str,
    body: AssignResponderRequest,
    responder: User = Depends(require_roles({"responder", "admin"})),
    db: Session = Depends(get_db),
) -> dict:
    event = db.get(EmergencyEvent, event_id)
    if event is None:
        raise HTTPException(status_code=404, detail="Emergency event not found.")
    assignment = ResponseAssignment(
        event_id=event.id,
        unit_code=body.unit_code.strip(),
        responder_user_id=responder.id,
        eta_seconds=body.eta_seconds,
        assignment_status="assigned",
    )
    db.add(assignment)
    db.add(
        AuditLog(
            actor_user_id=responder.id,
            action="responder.assign",
            resource_type="emergency_event",
            resource_id=event.id,
            details_json={"unit_code": assignment.unit_code},
        )
    )
    db.commit()
    return {
        "event_id": event.id,
        "unit_code": assignment.unit_code,
        "eta_seconds": assignment.eta_seconds,
        "status": "assigned_internal_only",
        "notice": "Internal coordination logged. No municipal 911/EMS dispatch performed.",
    }


@responders_router.post("/events/{event_id}/resolve")
async def responder_resolve_event(
    event_id: str,
    responder: User = Depends(require_roles({"responder", "admin"})),
    db: Session = Depends(get_db),
) -> dict:
    event = db.get(EmergencyEvent, event_id)
    if event is None:
        raise HTTPException(status_code=404, detail="Emergency event not found.")
    event.status = "resolved"
    event.resolved_at = datetime.now(timezone.utc)
    event.resolution_notes = "Resolved via Responder Operations Center."
    db.add(
        AuditLog(
            actor_user_id=responder.id,
            action="responder.resolve",
            resource_type="emergency_event",
            resource_id=event.id,
            details_json={},
        )
    )
    db.commit()
    return {"event_id": event.id, "status": event.status}
