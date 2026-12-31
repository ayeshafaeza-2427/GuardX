from __future__ import annotations

from datetime import datetime, timedelta, timezone

from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.models.entities import CheckIn, EmergencyContact, NotificationQueueItem, User
from app.services.notifications import notification_service


def enqueue_notification(
    db: Session,
    *,
    user_id: str | None,
    event_ref: str,
    recipient_label: str,
    phone: str | None,
    email: str | None,
    channel: str,
    message_summary: str,
    is_simulated_event: bool = True,
    max_attempts: int = 3,
) -> NotificationQueueItem:
    item = NotificationQueueItem(
        user_id=user_id,
        event_ref=event_ref,
        recipient_label=recipient_label,
        phone=phone,
        email=email,
        channel=channel,
        message_summary=message_summary,
        is_simulated_event=is_simulated_event,
        status="pending",
        attempts=0,
        max_attempts=max_attempts,
        next_retry_at=datetime.now(timezone.utc),
    )
    db.add(item)
    db.flush()
    return item


async def process_notification_queue(db: Session, *, limit: int = 50) -> dict:
    now = datetime.now(timezone.utc)
    items = list(
        db.scalars(
            select(NotificationQueueItem)
            .where(
                NotificationQueueItem.status.in_(["pending", "retrying"]),
                or_(
                    NotificationQueueItem.next_retry_at.is_(None),
                    NotificationQueueItem.next_retry_at <= now,
                ),
            )
            .order_by(NotificationQueueItem.created_at.asc())
            .limit(limit)
        ).all()
    )

    stats = {"processed": 0, "sent": 0, "simulated": 0, "retrying": 0, "failed": 0}
    for item in items:
        item.attempts += 1
        user = db.get(User, item.user_id) if item.user_id else None
        user_name = user.profile.full_name if (user and user.profile) else "GuardX Member"
        res = await notification_service.notify_contact(
            event_id=item.event_ref,
            user_name=user_name,
            contact_name=item.recipient_label,
            phone=item.phone,
            email=item.email,
            channel=item.channel,
            location_summary=item.message_summary,
            share_url=None,
            is_simulated_event=item.is_simulated_event,
        )
        stats["processed"] += 1
        if res.delivery_status == "simulated":
            item.status = "simulated"
            item.last_error = None
            stats["simulated"] += 1
        elif res.delivery_status == "sent":
            item.status = "sent"
            item.sent_at = datetime.now(timezone.utc)
            item.last_error = None
            stats["sent"] += 1
        else:
            item.last_error = res.provider_message
            if item.attempts < item.max_attempts:
                backoff_sec = 30 * (2 ** (item.attempts - 1))
                item.status = "retrying"
                item.next_retry_at = datetime.now(timezone.utc) + timedelta(seconds=backoff_sec)
                stats["retrying"] += 1
            else:
                item.status = "failed"
                stats["failed"] += 1

    db.commit()
    return stats


async def evaluate_all_overdue_checkins(db: Session, *, is_simulated: bool = True) -> dict:
    now = datetime.now(timezone.utc)
    rows = list(
        db.scalars(select(CheckIn).where(CheckIn.status.in_(["scheduled", "active"]))).all()
    )
    escalated = 0
    queued = 0
    for c in rows:
        rem = c.reminder_at if c.reminder_at.tzinfo else c.reminder_at.replace(tzinfo=timezone.utc)
        if rem + timedelta(minutes=c.grace_minutes) <= now:
            c.status = "escalated"
            escalated += 1
            contacts = list(
                db.scalars(select(EmergencyContact).where(EmergencyContact.user_id == c.user_id)).all()
            )
            for cnt in contacts:
                enqueue_notification(
                    db,
                    user_id=c.user_id,
                    event_ref=f"CHECKIN-{c.id[:8]}",
                    recipient_label=cnt.name,
                    phone=cnt.phone,
                    email=cnt.email,
                    channel="sms" if cnt.sms_enabled else "email",
                    message_summary=f"Missed safety check-in '{c.title}' (destination: {c.destination}).",
                    is_simulated_event=is_simulated,
                )
                queued += 1
    db.commit()
    return {"evaluated": len(rows), "escalated_checkins": escalated, "notifications_queued": queued}
