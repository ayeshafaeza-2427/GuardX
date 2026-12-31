from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.database import get_db
from app.core.security import generate_opaque_token, get_current_user, hash_opaque_token
from app.models.entities import (
    AuditLog,
    CircleMember,
    EmergencyAcknowledgment,
    EmergencyContact,
    EmergencyEvent,
    EmergencyNotification,
    InAppNotification,
    LocationSharingPermission,
    LocationUpdate,
    SafetyCircle,
    User,
)
from app.schemas.domains import (
    AcknowledgmentResponse,
    NotificationRecordResponse,
    SosAcknowledgeRequest,
    SosActionRequest,
    SosEventResponse,
    SosTriggerRequest,
)
from app.services.notifications import notification_service
from app.services.ws_manager import ws_manager

settings = get_settings()
router = APIRouter(prefix="/sos", tags=["SOS Events"])


def _serialize_event(
    event: EmergencyEvent,
    *,
    share_url: str | None = None,
    share_expires_at: datetime | None = None,
) -> SosEventResponse:
    return SosEventResponse(
        id=event.id,
        mode=event.mode,
        status=event.status,
        is_simulated=event.is_simulated,
        location_permission_granted=event.location_permission_granted,
        latitude=event.latitude,
        longitude=event.longitude,
        accuracy_meters=event.accuracy_meters,
        location_label=event.location_label,
        trigger_notes=event.trigger_notes,
        resolution_notes=event.resolution_notes,
        share_url=share_url,
        share_expires_at=share_expires_at,
        created_at=event.created_at,
        updated_at=event.updated_at,
        cancelled_at=event.cancelled_at,
        resolved_at=event.resolved_at,
        notifications=[
            NotificationRecordResponse(
                id=n.id,
                layer=n.layer,
                recipient_label=n.recipient_label,
                channel=n.channel,
                provider_name=n.provider_name,
                delivery_status=n.delivery_status,
                provider_message=n.provider_message,
                is_simulated=n.is_simulated,
                sent_at=n.sent_at,
                created_at=n.created_at,
            )
            for n in sorted(event.notifications, key=lambda x: (x.layer, x.created_at))
        ],
        acknowledgments=[
            AcknowledgmentResponse(
                id=a.id,
                acknowledged_by=a.acknowledged_by,
                actor_type=a.actor_type,
                note=a.note,
                created_at=a.created_at,
            )
            for a in sorted(event.acknowledgments, key=lambda x: x.created_at)
        ],
    )


def _get_owned_event(db: Session, event_id: str, user: User) -> EmergencyEvent:
    event = db.get(EmergencyEvent, event_id)
    if event is None or event.user_id != user.id:
        raise HTTPException(status_code=404, detail="Emergency incident not found.")
    return event


@router.post("/activate", response_model=SosEventResponse, status_code=status.HTTP_201_CREATED)
@router.post("/trigger", response_model=SosEventResponse, status_code=status.HTTP_201_CREATED)
async def activate_sos(
    body: SosTriggerRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SosEventResponse:
    has_coords = body.location_permission_granted and body.latitude is not None and body.longitude is not None
    event = EmergencyEvent(
        user_id=user.id,
        mode=body.mode,
        status="active",
        is_simulated=body.is_simulated,
        location_permission_granted=body.location_permission_granted,
        latitude=body.latitude if has_coords else None,
        longitude=body.longitude if has_coords else None,
        accuracy_meters=body.accuracy_meters if has_coords else None,
        location_label=body.location_label or ("Location permission not granted" if not has_coords else None),
        trigger_notes=body.trigger_notes,
    )
    db.add(event)
    db.flush()

    # Optional auto-expiring live location share scoped to this SOS (only with explicit permission!)
    share_path: str | None = None
    share_expires_at: datetime | None = None
    if body.location_permission_granted:
        raw_token = generate_opaque_token(24)
        share_expires_at = datetime.now(timezone.utc) + timedelta(
            minutes=min(body.share_duration_minutes, settings.MAX_LOCATION_SHARE_MINUTES)
        )
        share = LocationSharingPermission(
            user_id=user.id,
            sos_event_id=event.id,
            token_hash=hash_opaque_token(raw_token),
            recipient_label=f"Active SOS {event.id[:8]}",
            permission_granted=True,
            last_latitude=event.latitude,
            last_longitude=event.longitude,
            last_accuracy_meters=event.accuracy_meters,
            last_location_at=datetime.now(timezone.utc) if has_coords else None,
            expires_at=share_expires_at,
            revoked=False,
        )
        db.add(share)
        db.flush()
        share_path = f"/api/v1/locations/shared/{raw_token}"

        if has_coords:
            db.add(
                LocationUpdate(
                    user_id=user.id,
                    share_id=share.id,
                    sos_event_id=event.id,
                    latitude=event.latitude,  # type: ignore[arg-type]
                    longitude=event.longitude,  # type: ignore[arg-type]
                    accuracy_meters=event.accuracy_meters,
                )
            )

    # Notify user's real saved emergency contacts via configurable provider
    contacts = list(
        db.scalars(
            select(EmergencyContact)
            .where(EmergencyContact.user_id == user.id)
            .order_by(EmergencyContact.priority.asc())
        ).all()
    )
    user_name = user.profile.full_name if user.profile else user.email
    loc_summary = (
        f"{event.latitude:.5f}, {event.longitude:.5f}"
        if (event.latitude is not None and event.longitude is not None)
        else (event.location_label or "Location unavailable (permission not granted)")
    )

    if not contacts:
        db.add(
            EmergencyNotification(
                event_id=event.id,
                layer=1,
                recipient_label="No Trusted Contacts Configured",
                channel="none",
                provider_name="system",
                delivery_status="skipped",
                provider_message="Add emergency contacts in Safety Circle to send alerts.",
                is_simulated=event.is_simulated,
            )
        )
    else:
        for c in contacts:
            preferred_channel = "sms" if c.sms_enabled else "email" if c.email else "push"
            res = await notification_service.notify_contact(
                event_id=event.id,
                user_name=user_name,
                contact_name=c.name,
                phone=c.phone,
                email=c.email,
                channel=preferred_channel,
                location_summary=loc_summary,
                share_url=share_path,
                is_simulated_event=event.is_simulated,
            )
            db.add(
                EmergencyNotification(
                    event_id=event.id,
                    contact_id=c.id,
                    layer=1,
                    recipient_label=c.name,
                    recipient_target=c.phone if preferred_channel == "sms" else c.email,
                    channel=res.channel,
                    provider_name=res.provider_name,
                    delivery_status=res.delivery_status,
                    provider_message=res.provider_message,
                    is_simulated=res.is_simulated,
                    sent_at=res.sent_at,
                )
            )

    # Layer 2 — Family Safety Group integration (notify consented fellow members honestly)
    memberships = list(db.scalars(select(CircleMember).where(CircleMember.user_id == user.id)).all())
    notified_family_user_ids: set[str] = set()
    for mem in memberships:
        circle = db.get(SafetyCircle, mem.circle_id)
        peers = list(
            db.scalars(
                select(CircleMember).where(
                    CircleMember.circle_id == mem.circle_id,
                    CircleMember.user_id != user.id,
                )
            ).all()
        )
        for peer in peers:
            if peer.user_id in notified_family_user_ids:
                continue
            notified_family_user_ids.add(peer.user_id)
            peer_user = db.get(User, peer.user_id)
            if not peer_user:
                continue
            peer_name = peer_user.profile.full_name if peer_user.profile else peer_user.email
            peer_phone = peer_user.profile.phone if peer_user.profile else None
            res = await notification_service.notify_contact(
                event_id=event.id,
                user_name=user_name,
                contact_name=f"{peer_name} ({circle.name if circle else 'Family Group'})",
                phone=peer_phone,
                email=peer_user.email,
                channel="email" if peer_user.email else "push",
                location_summary=loc_summary,
                share_url=share_path if peer.share_live_location else None,
                is_simulated_event=event.is_simulated,
            )
            db.add(
                InAppNotification(
                    user_id=peer.user_id,
                    category="sos_alert",
                    title="[SIMULATED] SOS Alert" if event.is_simulated else f"SOS Alert from {user_name}",
                    body=(
                        f"{user_name} activated {'simulated ' if event.is_simulated else ''}SOS "
                        f"in {circle.name if circle else 'Guardian Circle'} ({loc_summary}). "
                        "GuardX is not an emergency responder service."
                    ),
                    delivery_status="delivered",
                    is_read=False,
                    related_id=event.id,
                    is_demo=event.is_simulated,
                )
            )
            db.add(
                EmergencyNotification(
                    event_id=event.id,
                    layer=2,
                    recipient_label=f"{peer_name} (Guardian Circle)",
                    recipient_target=peer_user.email,
                    channel=res.channel,
                    provider_name=res.provider_name,
                    delivery_status=res.delivery_status,
                    provider_message=res.provider_message,
                    is_simulated=res.is_simulated,
                    sent_at=res.sent_at,
                )
            )

    # Layer 3 — honest status: GuardX never fabricates 911 dispatch
    db.add(
        EmergencyNotification(
            event_id=event.id,
            layer=3,
            recipient_label="Emergency Services (Direct Call Required)",
            channel="dispatch",
            provider_name="manual_only",
            delivery_status="skipped",
            provider_message=(
                "GuardX does not automatically dial 911/112. Call local emergency services directly if in danger."
            ),
            is_simulated=event.is_simulated,
        )
    )

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="sos.activate",
            resource_type="emergency_event",
            resource_id=event.id,
            details_json={
                "mode": event.mode,
                "is_simulated": event.is_simulated,
                "contacts_targeted": len(contacts),
                "location_permission_granted": event.location_permission_granted,
            },
        )
    )
    db.commit()
    db.refresh(event)

    payload = _serialize_event(event, share_url=share_path, share_expires_at=share_expires_at)
    await ws_manager.broadcast(
        user.id,
        {"event": "sos.activated", "data": payload.model_dump(mode="json")},
    )
    return payload


@router.get("/active", response_model=SosEventResponse | None)
async def get_active_sos(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SosEventResponse | None:
    event = db.scalar(
        select(EmergencyEvent)
        .where(EmergencyEvent.user_id == user.id, EmergencyEvent.status == "active")
        .order_by(EmergencyEvent.created_at.desc())
    )
    if event is None:
        return None
    return _serialize_event(event)


@router.get("/history", response_model=list[SosEventResponse])
async def get_sos_history(
    limit: int = Query(default=25, ge=1, le=100),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[SosEventResponse]:
    rows = list(
        db.scalars(
            select(EmergencyEvent)
            .where(EmergencyEvent.user_id == user.id)
            .order_by(EmergencyEvent.created_at.desc())
            .limit(limit)
        ).all()
    )
    return [_serialize_event(e) for e in rows]


@router.get("/{event_id}", response_model=SosEventResponse)
async def get_sos_event(
    event_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SosEventResponse:
    return _serialize_event(_get_owned_event(db, event_id, user))


@router.post("/{event_id}/cancel", response_model=SosEventResponse)
async def cancel_sos(
    event_id: str,
    body: SosActionRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SosEventResponse:
    event = _get_owned_event(db, event_id, user)
    if event.status != "active":
        raise HTTPException(status_code=400, detail=f"Cannot cancel incident in status '{event.status}'.")

    now = datetime.now(timezone.utc)
    event.status = "cancelled"
    event.cancelled_at = now
    event.resolution_notes = body.notes or "Cancelled by user (false alarm)."

    # Automatically revoke linked SOS location shares
    shares = list(
        db.scalars(
            select(LocationSharingPermission).where(
                LocationSharingPermission.sos_event_id == event.id,
                LocationSharingPermission.revoked.is_(False),
            )
        ).all()
    )
    for sh in shares:
        sh.revoked = True
        sh.revoked_at = now

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="sos.cancel",
            resource_type="emergency_event",
            resource_id=event.id,
            details_json={"revoked_shares": len(shares)},
        )
    )
    db.commit()
    db.refresh(event)

    payload = _serialize_event(event)
    await ws_manager.broadcast(user.id, {"event": "sos.cancelled", "data": payload.model_dump(mode="json")})
    return payload


@router.post("/{event_id}/resolve", response_model=SosEventResponse)
async def resolve_sos(
    event_id: str,
    body: SosActionRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SosEventResponse:
    event = _get_owned_event(db, event_id, user)
    if event.status != "active":
        raise HTTPException(status_code=400, detail=f"Cannot resolve incident in status '{event.status}'.")

    now = datetime.now(timezone.utc)
    event.status = "resolved"
    event.resolved_at = now
    event.resolution_notes = body.notes or "Marked safe and resolved by user."

    shares = list(
        db.scalars(
            select(LocationSharingPermission).where(
                LocationSharingPermission.sos_event_id == event.id,
                LocationSharingPermission.revoked.is_(False),
            )
        ).all()
    )
    for sh in shares:
        sh.revoked = True
        sh.revoked_at = now

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="sos.resolve",
            resource_type="emergency_event",
            resource_id=event.id,
            details_json={"revoked_shares": len(shares)},
        )
    )
    db.commit()
    db.refresh(event)

    payload = _serialize_event(event)
    await ws_manager.broadcast(user.id, {"event": "sos.resolved", "data": payload.model_dump(mode="json")})
    return payload


class OfflineSmsLogEntry(BaseModel):
    recipient_label: str = Field(..., min_length=1, max_length=120)
    phone: str | None = Field(default=None, max_length=32)
    delivery_status: str = Field(..., pattern="^(sent|delivered|failed|queued|permission_denied|unsupported)$")
    message: str | None = Field(default=None, max_length=500)


class OfflineSosSyncRequest(BaseModel):
    client_event_id: str | None = Field(default=None, max_length=80)
    mode: str = Field(default="offline_sms", pattern="^(standard|silent|voice|shake|offline_sms)$")
    status: str = Field(default="active", pattern="^(active|cancelled|resolved)$")
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    accuracy_meters: float | None = Field(default=None, ge=0)
    location_label: str | None = Field(default=None, max_length=255)
    trigger_notes: str | None = Field(default=None, max_length=500)
    is_simulated: bool = False
    triggered_at: datetime | None = None
    sms_logs: list[OfflineSmsLogEntry] = Field(default_factory=list)


@router.post("/sync-offline", response_model=SosEventResponse, status_code=status.HTTP_201_CREATED)
async def sync_offline_sos(
    body: OfflineSosSyncRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SosEventResponse:
    """Syncs an emergency incident created offline on mobile once connectivity returns."""
    has_coords = body.latitude is not None and body.longitude is not None
    event = EmergencyEvent(
        user_id=user.id,
        mode=body.mode,
        status=body.status,
        is_simulated=body.is_simulated,
        location_permission_granted=has_coords,
        latitude=body.latitude if has_coords else None,
        longitude=body.longitude if has_coords else None,
        accuracy_meters=body.accuracy_meters if has_coords else None,
        location_label=body.location_label or (
            f"Offline GPS {body.latitude:.5f}, {body.longitude:.5f}" if has_coords else "Location unavailable offline"
        ),
        trigger_notes=(body.trigger_notes or f"Synced offline event {body.client_event_id or ''}").strip(),
    )
    if body.status == "resolved":
        event.resolved_at = datetime.now(timezone.utc)
    elif body.status == "cancelled":
        event.cancelled_at = datetime.now(timezone.utc)
    db.add(event)
    db.flush()

    for log in body.sms_logs:
        db.add(
            EmergencyNotification(
                event_id=event.id,
                layer=1,
                recipient_label=log.recipient_label,
                recipient_target=log.phone,
                channel="sms",
                provider_name="android_native_sms",
                delivery_status=log.delivery_status,
                provider_message=log.message or f"Native device SMS status: {log.delivery_status}",
                is_simulated=False,
                sent_at=body.triggered_at or datetime.now(timezone.utc)
                if log.delivery_status in {"sent", "delivered"}
                else None,
            )
        )

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="sos.sync_offline",
            resource_type="emergency_event",
            resource_id=event.id,
            details_json={"client_event_id": body.client_event_id, "sms_logs": len(body.sms_logs)},
        )
    )
    db.commit()
    db.refresh(event)
    payload = _serialize_event(event)
    await ws_manager.broadcast(user.id, {"event": "sos.synced", "data": payload.model_dump(mode="json")})
    return payload


@router.post("/{event_id}/sms-status", response_model=SosEventResponse)
async def record_native_sms_status(
    event_id: str,
    logs: list[OfflineSmsLogEntry],
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SosEventResponse:
    """Appends real device-level Android SMS delivery/failure logs to an SOS incident."""
    event = _get_owned_event(db, event_id, user)
    now = datetime.now(timezone.utc)
    for log in logs:
        db.add(
            EmergencyNotification(
                event_id=event.id,
                layer=1,
                recipient_label=log.recipient_label,
                recipient_target=log.phone,
                channel="sms",
                provider_name="android_native_sms",
                delivery_status=log.delivery_status,
                provider_message=log.message or f"Device SMS status: {log.delivery_status}",
                is_simulated=False,
                sent_at=now if log.delivery_status in {"sent", "delivered"} else None,
            )
        )
    db.commit()
    db.refresh(event)
    return _serialize_event(event)


@router.post("/{event_id}/acknowledge", response_model=SosEventResponse)
async def acknowledge_sos(
    event_id: str,
    body: SosAcknowledgeRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SosEventResponse:
    event = _get_owned_event(db, event_id, user)
    db.add(
        EmergencyAcknowledgment(
            event_id=event.id,
            acknowledged_by=body.acknowledged_by.strip(),
            actor_type=body.actor_type,
            note=body.note,
        )
    )
    db.commit()
    db.refresh(event)
    payload = _serialize_event(event)
    await ws_manager.broadcast(user.id, {"event": "sos.acknowledged", "data": payload.model_dump(mode="json")})
    return payload
