from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.security import get_current_user
from app.models.entities import AuditLog, CheckIn, EmergencyContact, User
from app.services.notifications import notification_service

router = APIRouter(prefix="/check-ins", tags=["Smart Check-Ins"])


class CheckInCreateRequest(BaseModel):
    title: str = Field(..., min_length=2, max_length=160)
    destination: str = Field(..., min_length=2, max_length=255)
    reminder_at: datetime
    grace_minutes: int = Field(default=10, ge=1, le=120)
    recurring_days: list[str] = Field(default_factory=list)


def _ensure_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _serialize(c: CheckIn) -> dict:
    rem = _ensure_utc(c.reminder_at)
    esc = rem + timedelta(minutes=c.grace_minutes)
    return {
        "id": c.id,
        "title": c.title,
        "destination": c.destination,
        "reminder_at": rem.isoformat(),
        "escalation_at": esc.isoformat(),
        "grace_minutes": c.grace_minutes,
        "status": c.status,
        "recurring_days": c.recurring_days,
        "is_overdue": c.status in {"scheduled", "active"} and esc <= datetime.now(timezone.utc),
        "created_at": c.created_at.isoformat(),
    }


@router.get("")
async def list_checkins(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = list(
        db.scalars(
            select(CheckIn).where(CheckIn.user_id == user.id).order_by(CheckIn.reminder_at.desc()).limit(50)
        ).all()
    )
    return [_serialize(r) for r in rows]


@router.post("", status_code=status.HTTP_201_CREATED)
async def create_checkin(
    body: CheckInCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    c = CheckIn(
        user_id=user.id,
        title=body.title.strip(),
        destination=body.destination.strip(),
        reminder_at=_ensure_utc(body.reminder_at),
        grace_minutes=body.grace_minutes,
        status="scheduled",
        recurring_days=body.recurring_days,
    )
    db.add(c)
    db.flush()
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="checkin.create",
            resource_type="check_in",
            resource_id=c.id,
            details_json={"grace_minutes": c.grace_minutes},
        )
    )
    db.commit()
    db.refresh(c)
    return _serialize(c)


@router.post("/{checkin_id}/confirm")
async def confirm_checkin(
    checkin_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    c = db.get(CheckIn, checkin_id)
    if c is None or c.user_id != user.id:
        raise HTTPException(status_code=404, detail="Check-in not found.")
    c.status = "confirmed"
    db.commit()
    db.refresh(c)
    return _serialize(c)


@router.post("/{checkin_id}/extend")
async def extend_checkin(
    checkin_id: str,
    minutes: int = 10,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    if minutes < 1 or minutes > 120:
        raise HTTPException(status_code=400, detail="Extension must be between 1 and 120 minutes.")
    c = db.get(CheckIn, checkin_id)
    if c is None or c.user_id != user.id:
        raise HTTPException(status_code=404, detail="Check-in not found.")
    c.grace_minutes += minutes
    db.commit()
    db.refresh(c)
    return _serialize(c)


@router.post("/evaluate-overdue")
async def evaluate_overdue_checkins(
    is_simulated: bool = True,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    now = datetime.now(timezone.utc)
    rows = list(
        db.scalars(
            select(CheckIn).where(CheckIn.user_id == user.id, CheckIn.status.in_(["scheduled", "active"]))
        ).all()
    )
    contacts = list(
        db.scalars(select(EmergencyContact).where(EmergencyContact.user_id == user.id)).all()
    )
    user_name = user.profile.full_name if user.profile else user.email

    escalated: list[dict] = []
    for c in rows:
        deadline = _ensure_utc(c.reminder_at) + timedelta(minutes=c.grace_minutes)
        if deadline <= now:
            c.status = "escalated"
            notifs = []
            for cnt in contacts:
                res = await notification_service.notify_contact(
                    event_id=f"CHECKIN-{c.id[:8]}",
                    user_name=user_name,
                    contact_name=cnt.name,
                    phone=cnt.phone,
                    email=cnt.email,
                    channel="sms" if cnt.sms_enabled else "email",
                    location_summary=f"Missed check-in for destination: {c.destination}",
                    share_url=None,
                    is_simulated_event=is_simulated,
                )
                notifs.append(
                    {
                        "recipient": cnt.name,
                        "provider": res.provider_name,
                        "delivery_status": res.delivery_status,
                        "is_simulated": res.is_simulated,
                        "message": res.provider_message,
                    }
                )
            escalated.append({"checkin_id": c.id, "title": c.title, "notifications": notifs})

    db.commit()
    return {"evaluated": len(rows), "escalated_count": len(escalated), "escalated": escalated}


@router.delete("/{checkin_id}")
async def delete_checkin(
    checkin_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    c = db.get(CheckIn, checkin_id)
    if c is None or c.user_id != user.id:
        raise HTTPException(status_code=404, detail="Check-in not found.")
    db.delete(c)
    db.commit()
    return {"status": "deleted", "id": checkin_id}
