from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.database import get_db
from app.core.security import generate_opaque_token, get_current_user, hash_opaque_token
from app.models.entities import AuditLog, LocationSharingPermission, LocationUpdate, User
from app.schemas.domains import LocationPingRequest, LocationShareCreateRequest, LocationShareResponse
from app.services.ws_manager import ws_manager

settings = get_settings()
router = APIRouter(prefix="/locations", tags=["Location Telemetry"])


def _ensure_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _is_share_active(sh: LocationSharingPermission) -> bool:
    return (not sh.revoked) and (_ensure_utc(sh.expires_at) > datetime.now(timezone.utc))


def _to_response(sh: LocationSharingPermission, raw_token: str | None = None) -> LocationShareResponse:
    return LocationShareResponse(
        id=sh.id,
        recipient_label=sh.recipient_label,
        sos_event_id=sh.sos_event_id,
        permission_granted=sh.permission_granted,
        last_latitude=sh.last_latitude,
        last_longitude=sh.last_longitude,
        last_accuracy_meters=sh.last_accuracy_meters,
        last_location_at=sh.last_location_at,
        expires_at=sh.expires_at,
        revoked=sh.revoked,
        is_active=_is_share_active(sh),
        share_token=raw_token,
        share_path=f"/api/v1/locations/shared/{raw_token}" if raw_token else None,
        created_at=sh.created_at,
    )


@router.post("/share", response_model=LocationShareResponse, status_code=status.HTTP_201_CREATED)
async def create_location_share(
    body: LocationShareCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> LocationShareResponse:
    if not body.permission_granted:
        raise HTTPException(
            status_code=400,
            detail="Explicit location sharing permission must be granted to create a share link.",
        )

    duration = min(body.duration_minutes, settings.MAX_LOCATION_SHARE_MINUTES)
    raw_token = generate_opaque_token(24)
    now = datetime.now(timezone.utc)
    expires_at = now + timedelta(minutes=duration)

    share = LocationSharingPermission(
        user_id=user.id,
        sos_event_id=body.sos_event_id,
        token_hash=hash_opaque_token(raw_token),
        recipient_label=body.recipient_label.strip(),
        permission_granted=True,
        last_latitude=body.latitude,
        last_longitude=body.longitude,
        last_accuracy_meters=body.accuracy_meters,
        last_location_at=now if (body.latitude is not None and body.longitude is not None) else None,
        expires_at=expires_at,
        revoked=False,
    )
    db.add(share)
    db.flush()

    if body.latitude is not None and body.longitude is not None:
        db.add(
            LocationUpdate(
                user_id=user.id,
                share_id=share.id,
                sos_event_id=body.sos_event_id,
                latitude=body.latitude,
                longitude=body.longitude,
                accuracy_meters=body.accuracy_meters,
            )
        )

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="location_share.create",
            resource_type="location_sharing_permission",
            resource_id=share.id,
            details_json={"duration_minutes": duration, "recipient_label": share.recipient_label},
        )
    )
    db.commit()
    db.refresh(share)
    return _to_response(share, raw_token=raw_token)


@router.get("/share", response_model=list[LocationShareResponse])
async def list_location_shares(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[LocationShareResponse]:
    rows = list(
        db.scalars(
            select(LocationSharingPermission)
            .where(LocationSharingPermission.user_id == user.id)
            .order_by(LocationSharingPermission.created_at.desc())
            .limit(30)
        ).all()
    )
    return [_to_response(r) for r in rows]


@router.delete("/share/{share_id}")
async def revoke_location_share(
    share_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    share = db.get(LocationSharingPermission, share_id)
    if share is None or share.user_id != user.id:
        raise HTTPException(status_code=404, detail="Location share not found.")
    share.revoked = True
    share.revoked_at = datetime.now(timezone.utc)
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="location_share.revoke",
            resource_type="location_sharing_permission",
            resource_id=share.id,
            details_json={},
        )
    )
    db.commit()
    await ws_manager.broadcast(user.id, {"event": "location.stopped", "share_id": share.id})
    return {"status": "revoked", "id": share.id}


@router.post("/ping")
async def record_location_ping(
    body: LocationPingRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    now = datetime.now(timezone.utc)
    share: LocationSharingPermission | None = None
    if body.share_id:
        share = db.get(LocationSharingPermission, body.share_id)
        if share is None or share.user_id != user.id:
            raise HTTPException(status_code=404, detail="Location share not found.")
        if not _is_share_active(share):
            raise HTTPException(status_code=410, detail="Location share has expired or been stopped by the user.")
        share.last_latitude = body.latitude
        share.last_longitude = body.longitude
        share.last_accuracy_meters = body.accuracy_meters
        share.last_location_at = now

    update = LocationUpdate(
        user_id=user.id,
        share_id=share.id if share else None,
        sos_event_id=body.sos_event_id,
        latitude=body.latitude,
        longitude=body.longitude,
        accuracy_meters=body.accuracy_meters,
        heading=body.heading,
        speed_mps=body.speed_mps,
        battery_percent=body.battery_percent,
    )
    db.add(update)
    db.commit()
    db.refresh(update)

    payload = {
        "id": update.id,
        "latitude": update.latitude,
        "longitude": update.longitude,
        "accuracy_meters": update.accuracy_meters,
        "battery_percent": update.battery_percent,
        "timestamp": update.created_at.isoformat(),
    }
    await ws_manager.broadcast(user.id, {"event": "location.ping", "data": payload})
    return payload


@router.get("/latest")
async def get_latest_location(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict | None:
    update = db.scalar(
        select(LocationUpdate)
        .where(LocationUpdate.user_id == user.id)
        .order_by(LocationUpdate.created_at.desc())
    )
    if update is None:
        return None
    return {
        "id": update.id,
        "latitude": update.latitude,
        "longitude": update.longitude,
        "accuracy_meters": update.accuracy_meters,
        "battery_percent": update.battery_percent,
        "timestamp": update.created_at.isoformat(),
    }


@router.get("/shared/{raw_token}")
async def view_shared_location(raw_token: str, db: Session = Depends(get_db)) -> dict:
    token_hash = hash_opaque_token(raw_token)
    share = db.scalar(
        select(LocationSharingPermission).where(LocationSharingPermission.token_hash == token_hash)
    )
    if share is None:
        raise HTTPException(status_code=404, detail="Shared location link not found.")
    if share.revoked:
        raise HTTPException(status_code=410, detail="Location sharing was stopped by the user.")
    if _ensure_utc(share.expires_at) <= datetime.now(timezone.utc):
        raise HTTPException(status_code=410, detail="This location sharing link has expired.")

    owner = db.get(User, share.user_id)
    return {
        "recipient_label": share.recipient_label,
        "shared_by": owner.profile.full_name if (owner and owner.profile) else "GuardX Member",
        "latitude": share.last_latitude,
        "longitude": share.last_longitude,
        "accuracy_meters": share.last_accuracy_meters,
        "last_location_at": share.last_location_at.isoformat() if share.last_location_at else None,
        "expires_at": share.expires_at.isoformat(),
        "is_active": True,
    }
