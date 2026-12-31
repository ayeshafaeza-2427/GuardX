from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.security import get_current_user
from app.models.entities import AuditLog, EmergencyContact, User
from app.schemas.domains import ContactCreateRequest, ContactResponse, ContactUpdateRequest

router = APIRouter(prefix="/contacts", tags=["Emergency Contacts"])


def _to_response(c: EmergencyContact) -> ContactResponse:
    return ContactResponse(
        id=c.id,
        name=c.name,
        relationship_label=c.relationship_label,
        phone=c.phone,
        email=c.email,
        priority=c.priority,
        sms_enabled=c.sms_enabled,
        push_enabled=c.push_enabled,
        is_verified=c.is_verified,
        created_at=c.created_at,
        updated_at=c.updated_at,
    )


@router.get("", response_model=list[ContactResponse])
async def list_contacts(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[ContactResponse]:
    rows = list(
        db.scalars(
            select(EmergencyContact)
            .where(EmergencyContact.user_id == user.id)
            .order_by(EmergencyContact.priority.asc(), EmergencyContact.created_at.asc())
        ).all()
    )
    return [_to_response(r) for r in rows]


@router.post("", response_model=ContactResponse, status_code=status.HTTP_201_CREATED)
async def create_contact(
    body: ContactCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ContactResponse:
    contact = EmergencyContact(
        user_id=user.id,
        name=body.name.strip(),
        relationship_label=body.relationship_label.strip(),
        phone=body.phone.strip(),
        email=body.email.strip().lower() if body.email else None,
        priority=body.priority,
        sms_enabled=body.sms_enabled,
        push_enabled=body.push_enabled,
        is_verified=False,
    )
    db.add(contact)
    db.flush()
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="contact.create",
            resource_type="emergency_contact",
            resource_id=contact.id,
            details_json={"priority": contact.priority},
        )
    )
    db.commit()
    db.refresh(contact)
    return _to_response(contact)


@router.get("/{contact_id}", response_model=ContactResponse)
async def get_contact(
    contact_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ContactResponse:
    contact = db.get(EmergencyContact, contact_id)
    if contact is None or contact.user_id != user.id:
        raise HTTPException(status_code=404, detail="Emergency contact not found.")
    return _to_response(contact)


@router.patch("/{contact_id}", response_model=ContactResponse)
async def update_contact(
    contact_id: str,
    body: ContactUpdateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ContactResponse:
    contact = db.get(EmergencyContact, contact_id)
    if contact is None or contact.user_id != user.id:
        raise HTTPException(status_code=404, detail="Emergency contact not found.")

    if body.name is not None:
        contact.name = body.name.strip()
    if body.relationship_label is not None:
        contact.relationship_label = body.relationship_label.strip()
    if body.phone is not None:
        contact.phone = body.phone.strip()
    if body.email is not None:
        contact.email = body.email.strip().lower() or None
    if body.priority is not None:
        contact.priority = body.priority
    if body.sms_enabled is not None:
        contact.sms_enabled = body.sms_enabled
    if body.push_enabled is not None:
        contact.push_enabled = body.push_enabled

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="contact.update",
            resource_type="emergency_contact",
            resource_id=contact.id,
            details_json={},
        )
    )
    db.commit()
    db.refresh(contact)
    return _to_response(contact)


@router.delete("/{contact_id}", status_code=status.HTTP_200_OK)
async def delete_contact(
    contact_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    contact = db.get(EmergencyContact, contact_id)
    if contact is None or contact.user_id != user.id:
        raise HTTPException(status_code=404, detail="Emergency contact not found.")
    db.delete(contact)
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="contact.delete",
            resource_type="emergency_contact",
            resource_id=contact_id,
            details_json={},
        )
    )
    db.commit()
    return {"status": "deleted", "id": contact_id}
