from __future__ import annotations

import secrets

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.security import get_current_user
from app.models.entities import AuditLog, Guardian, GuardianRequest, User

router = APIRouter(prefix="/guardians", tags=["Community Guardians"])


class GuardianRegisterRequest(BaseModel):
    radius_meters: int = Field(default=1000, ge=200, le=10000)


class GuardianDutyToggle(BaseModel):
    on_duty: bool


class AssistanceCreateRequest(BaseModel):
    corridor: str = Field(..., min_length=3, max_length=200)
    request_type: str = Field(default="Escort Request", max_length=64)
    urgency: str = Field(default="MEDIUM", pattern="^(LOW|MEDIUM|HIGH)$")
    summary: str = Field(..., min_length=5, max_length=1000)
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)


def _serialize_guardian(g: Guardian) -> dict:
    return {
        "id": g.id,
        "user_id": g.user_id,
        "badge_code": g.badge_code,
        "kyc_status": g.kyc_status,
        "on_duty": g.on_duty,
        "radius_meters": g.radius_meters,
        "created_at": g.created_at.isoformat(),
    }


def _serialize_req(r: GuardianRequest) -> dict:
    return {
        "id": r.id,
        "requester_user_id": r.requester_user_id,
        "assigned_guardian_id": r.assigned_guardian_id,
        "corridor": r.corridor,
        "request_type": r.request_type,
        "urgency": r.urgency,
        "summary": r.summary,
        "latitude": r.latitude,
        "longitude": r.longitude,
        "status": r.status,
        "notes": r.notes,
        "disclaimer": "Community Guardian coordination is volunteer peer support, not emergency services dispatch.",
        "created_at": r.created_at.isoformat(),
        "updated_at": r.updated_at.isoformat(),
    }


@router.get("/me")
async def get_my_guardian_profile(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict | None:
    g = db.scalar(select(Guardian).where(Guardian.user_id == user.id))
    return _serialize_guardian(g) if g else None


@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register_as_guardian(
    body: GuardianRegisterRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    existing = db.scalar(select(Guardian).where(Guardian.user_id == user.id))
    if existing is not None:
        return _serialize_guardian(existing)
    g = Guardian(
        user_id=user.id,
        badge_code=f"G-{secrets.randbelow(9000) + 1000}",
        kyc_status="pending",
        on_duty=False,
        radius_meters=body.radius_meters,
    )
    db.add(g)
    db.flush()
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="guardian.register",
            resource_type="guardian",
            resource_id=g.id,
            details_json={"kyc_status": "pending"},
        )
    )
    db.commit()
    db.refresh(g)
    return _serialize_guardian(g)


@router.patch("/me/duty")
async def toggle_guardian_duty(
    body: GuardianDutyToggle,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    g = db.scalar(select(Guardian).where(Guardian.user_id == user.id))
    if g is None:
        raise HTTPException(status_code=404, detail="Guardian profile not found. Register first.")
    if g.kyc_status != "approved" and body.on_duty:
        raise HTTPException(
            status_code=403,
            detail="Only admin-verified (approved) guardians may go on duty.",
        )
    g.on_duty = body.on_duty
    db.commit()
    db.refresh(g)
    return _serialize_guardian(g)


@router.get("/requests")
async def list_requests(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    g = db.scalar(select(Guardian).where(Guardian.user_id == user.id))
    role_name = user.role.name if user.role else "user"
    if (g and g.kyc_status == "approved") or role_name in {"admin", "responder"}:
        rows = list(db.scalars(select(GuardianRequest).order_by(GuardianRequest.created_at.desc()).limit(50)).all())
    else:
        rows = list(
            db.scalars(
                select(GuardianRequest)
                .where(GuardianRequest.requester_user_id == user.id)
                .order_by(GuardianRequest.created_at.desc())
                .limit(50)
            ).all()
        )
    return [_serialize_req(r) for r in rows]


@router.post("/requests", status_code=status.HTTP_201_CREATED)
async def create_assistance_request(
    body: AssistanceCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    req = GuardianRequest(
        requester_user_id=user.id,
        corridor=body.corridor.strip(),
        request_type=body.request_type.strip(),
        urgency=body.urgency,
        summary=body.summary.strip(),
        latitude=body.latitude,
        longitude=body.longitude,
        status="open",
    )
    db.add(req)
    db.flush()
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="guardian_request.create",
            resource_type="guardian_request",
            resource_id=req.id,
            details_json={"urgency": req.urgency},
        )
    )
    db.commit()
    db.refresh(req)
    return _serialize_req(req)


@router.post("/requests/{request_id}/accept")
async def accept_request(
    request_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    g = db.scalar(select(Guardian).where(Guardian.user_id == user.id))
    if g is None or g.kyc_status != "approved":
        raise HTTPException(status_code=403, detail="Only admin-approved Community Guardians can accept requests.")
    req = db.get(GuardianRequest, request_id)
    if req is None:
        raise HTTPException(status_code=404, detail="Assistance request not found.")
    if req.status != "open":
        raise HTTPException(status_code=400, detail=f"Cannot accept request in status '{req.status}'.")
    req.assigned_guardian_id = g.id
    req.status = "accepted"
    db.commit()
    db.refresh(req)
    return _serialize_req(req)


@router.post("/requests/{request_id}/status")
async def update_request_status(
    request_id: str,
    new_status: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    if new_status not in {"completed", "cancelled", "reported"}:
        raise HTTPException(status_code=400, detail="Status must be completed, cancelled, or reported.")
    req = db.get(GuardianRequest, request_id)
    if req is None:
        raise HTTPException(status_code=404, detail="Assistance request not found.")
    g = db.scalar(select(Guardian).where(Guardian.user_id == user.id))
    role_name = user.role.name if user.role else "user"
    allowed = (
        req.requester_user_id == user.id
        or (g is not None and req.assigned_guardian_id == g.id)
        or role_name in {"admin", "responder"}
    )
    if not allowed:
        raise HTTPException(status_code=403, detail="Not authorized to update this request.")
    req.status = new_status
    db.commit()
    db.refresh(req)
    return _serialize_req(req)
