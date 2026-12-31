from __future__ import annotations

import secrets
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.security import get_current_user
from app.models.entities import AuditLog, CircleInvite, CircleMember, SafetyCircle, User

router = APIRouter(prefix="/circles", tags=["Family Safety Groups"])


class CircleCreateRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    circle_type: str = Field(default="family", pattern="^(family|campus|friends|travel)$")


class InviteCreateRequest(BaseModel):
    invitee_email: str = Field(..., min_length=5, max_length=255)
    expires_hours: int = Field(default=72, ge=1, le=720)


class InviteAcceptRequest(BaseModel):
    invite_code: str = Field(..., min_length=6, max_length=32)


class MemberPermissionRequest(BaseModel):
    share_live_location: bool


def _serialize_circle(db: Session, circle: SafetyCircle) -> dict:
    members = list(
        db.scalars(select(CircleMember).where(CircleMember.circle_id == circle.id)).all()
    )
    member_payload = []
    for m in members:
        u = db.get(User, m.user_id)
        member_payload.append(
            {
                "id": m.id,
                "user_id": m.user_id,
                "full_name": u.profile.full_name if (u and u.profile) else (u.email if u else "Member"),
                "email": u.email if u else "",
                "member_role": m.member_role,
                "share_live_location": m.share_live_location,
            }
        )
    invites = list(
        db.scalars(
            select(CircleInvite).where(CircleInvite.circle_id == circle.id, CircleInvite.status == "pending")
        ).all()
    )
    return {
        "id": circle.id,
        "name": circle.name,
        "circle_type": circle.circle_type,
        "owner_id": circle.owner_id,
        "members": member_payload,
        "pending_invites": [
            {
                "id": i.id,
                "invitee_email": i.invitee_email,
                "invite_code": i.invite_code,
                "expires_at": i.expires_at.isoformat(),
                "status": i.status,
            }
            for i in invites
        ],
        "created_at": circle.created_at.isoformat(),
    }


def _assert_member(db: Session, circle_id: str, user_id: str) -> tuple[SafetyCircle, CircleMember]:
    circle = db.get(SafetyCircle, circle_id)
    if circle is None:
        raise HTTPException(status_code=404, detail="Family group not found.")
    member = db.scalar(
        select(CircleMember).where(CircleMember.circle_id == circle_id, CircleMember.user_id == user_id)
    )
    if member is None:
        raise HTTPException(status_code=403, detail="You are not a member of this group.")
    return circle, member


@router.get("/family")
async def list_my_circles(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    memberships = list(
        db.scalars(select(CircleMember).where(CircleMember.user_id == user.id)).all()
    )
    circles = []
    for mem in memberships:
        c = db.get(SafetyCircle, mem.circle_id)
        if c:
            circles.append(_serialize_circle(db, c))
    return circles


@router.post("/family", status_code=status.HTTP_201_CREATED)
async def create_circle(
    body: CircleCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    circle = SafetyCircle(owner_id=user.id, name=body.name.strip(), circle_type=body.circle_type)
    db.add(circle)
    db.flush()
    db.add(
        CircleMember(
            circle_id=circle.id,
            user_id=user.id,
            member_role="owner",
            share_live_location=False,
        )
    )
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="family_group.create",
            resource_type="safety_circle",
            resource_id=circle.id,
            details_json={"name": circle.name},
        )
    )
    db.commit()
    db.refresh(circle)
    return _serialize_circle(db, circle)


@router.post("/family/{circle_id}/invites", status_code=status.HTTP_201_CREATED)
async def invite_member(
    circle_id: str,
    body: InviteCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    circle, mem = _assert_member(db, circle_id, user.id)
    if mem.member_role not in {"owner", "admin"} and circle.owner_id != user.id:
        raise HTTPException(status_code=403, detail="Only group owners/admins can invite members.")

    code = f"GX-{secrets.token_hex(4).upper()}"
    invite = CircleInvite(
        circle_id=circle.id,
        invited_by_user_id=user.id,
        invitee_email=body.invitee_email.strip().lower(),
        invite_code=code,
        status="pending",
        expires_at=datetime.now(timezone.utc) + timedelta(hours=body.expires_hours),
    )
    db.add(invite)
    db.commit()
    db.refresh(invite)
    return {
        "id": invite.id,
        "circle_id": circle.id,
        "invitee_email": invite.invitee_email,
        "invite_code": invite.invite_code,
        "expires_at": invite.expires_at.isoformat(),
        "status": invite.status,
        "note": "Share this invite code directly (external email delivery requires SMTP configuration).",
    }


@router.post("/family/join")
async def accept_invite(
    body: InviteAcceptRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    invite = db.scalar(select(CircleInvite).where(CircleInvite.invite_code == body.invite_code.strip().upper()))
    if invite is None or invite.status != "pending":
        raise HTTPException(status_code=404, detail="Valid pending invitation not found.")
    exp = invite.expires_at
    if exp.tzinfo is None:
        exp = exp.replace(tzinfo=timezone.utc)
    if exp <= datetime.now(timezone.utc):
        raise HTTPException(status_code=410, detail="This invitation has expired.")

    existing = db.scalar(
        select(CircleMember).where(CircleMember.circle_id == invite.circle_id, CircleMember.user_id == user.id)
    )
    if existing is None:
        db.add(
            CircleMember(
                circle_id=invite.circle_id,
                user_id=user.id,
                member_role="member",
                share_live_location=False,
            )
        )
    invite.status = "accepted"
    db.commit()
    circle = db.get(SafetyCircle, invite.circle_id)
    return _serialize_circle(db, circle)  # type: ignore[arg-type]


@router.patch("/family/{circle_id}/permissions")
async def update_my_location_permission(
    circle_id: str,
    body: MemberPermissionRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    circle, mem = _assert_member(db, circle_id, user.id)
    mem.share_live_location = body.share_live_location
    db.commit()
    return _serialize_circle(db, circle)


@router.delete("/family/{circle_id}/members/{member_user_id}")
async def remove_member(
    circle_id: str,
    member_user_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    circle, _my_mem = _assert_member(db, circle_id, user.id)
    if user.id != member_user_id and circle.owner_id != user.id:
        raise HTTPException(status_code=403, detail="Only the group owner can remove other members.")
    target = db.scalar(
        select(CircleMember).where(CircleMember.circle_id == circle_id, CircleMember.user_id == member_user_id)
    )
    if target is None:
        raise HTTPException(status_code=404, detail="Member not found.")
    db.delete(target)
    db.commit()
    return {"status": "removed", "user_id": member_user_id}
