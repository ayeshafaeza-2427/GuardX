from __future__ import annotations

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.v1.routers.auth import _to_user_summary
from app.core.config import get_settings
from app.core.database import get_db
from app.core.security import get_current_user
from app.models.entities import AuditLog, EvidenceRecord, MedicalProfile, Profile, User
from app.schemas.domains import MedicalProfileUpdateRequest, ProfileUpdateRequest, UserSummary

router = APIRouter(prefix="/users", tags=["Users & Medical"])


@router.get("/me", response_model=UserSummary)
async def get_my_profile(user: User = Depends(get_current_user)) -> UserSummary:
    return _to_user_summary(user)


@router.patch("/me", response_model=UserSummary)
async def update_my_profile(
    body: ProfileUpdateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> UserSummary:
    profile = user.profile
    if profile is None:
        profile = Profile(user_id=user.id, full_name=body.full_name or user.email.split("@")[0])
        db.add(profile)

    if body.full_name is not None:
        profile.full_name = body.full_name.strip()
    if body.phone is not None:
        profile.phone = body.phone.strip() or None
    if body.preferred_language is not None:
        profile.preferred_language = body.preferred_language
    if body.safety_mode is not None:
        profile.safety_mode = body.safety_mode
    if body.home_city is not None:
        profile.home_city = body.home_city.strip() or None

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="profile.update",
            resource_type="profile",
            resource_id=user.id,
            details_json={"fields": [k for k, v in body.model_dump().items() if v is not None]},
        )
    )
    db.commit()
    db.refresh(user)
    return _to_user_summary(user)


@router.get("/me/medical")
async def get_my_medical_profile(user: User = Depends(get_current_user)) -> dict:
    med = user.medical_profile
    if med is None:
        return {
            "full_name": user.profile.full_name if user.profile else user.email,
            "blood_type": None,
            "allergies": [],
            "conditions": [],
            "medications": [],
            "organ_donor": False,
            "emergency_notes": "",
            "primary_physician": "",
            "share_on_sos_consent": False,
            "qr_visible_consent": False,
        }
    return {
        "full_name": user.profile.full_name if user.profile else user.email,
        "blood_type": med.blood_type,
        "allergies": med.allergies,
        "conditions": med.conditions,
        "medications": med.medications,
        "organ_donor": med.organ_donor,
        "emergency_notes": med.emergency_notes or "",
        "primary_physician": med.primary_physician or "",
        "share_on_sos_consent": med.share_on_sos_consent,
        "qr_visible_consent": med.qr_visible_consent,
    }


@router.put("/me/medical")
async def upsert_my_medical_profile(
    body: MedicalProfileUpdateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    med = user.medical_profile
    if med is None:
        med = MedicalProfile(user_id=user.id)
        db.add(med)

    med.blood_type = body.blood_type
    med.allergies = body.allergies
    med.conditions = body.conditions
    med.medications = body.medications
    med.organ_donor = body.organ_donor
    med.emergency_notes = body.emergency_notes
    med.primary_physician = body.primary_physician
    med.share_on_sos_consent = body.share_on_sos_consent
    med.qr_visible_consent = body.qr_visible_consent

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="medical_profile.upsert",
            resource_type="medical_profile",
            resource_id=user.id,
            details_json={"share_on_sos_consent": body.share_on_sos_consent},
        )
    )
    db.commit()
    return await get_my_medical_profile(user)


@router.delete("/me")
async def delete_my_account(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    """GDPR/privacy self-service deletion: deletes user, sessions, contacts, twin & vault files."""
    from pathlib import Path

    root = Path(get_settings().EVIDENCE_STORAGE_DIR).resolve()
    ev_rows = list(db.scalars(select(EvidenceRecord).where(EvidenceRecord.user_id == user.id)).all())
    for rec in ev_rows:
        target = (root / Path(rec.storage_key).name).resolve()
        if target.parent == root and target.exists():
            target.unlink()

    user_id = user.id
    db.delete(user)
    db.commit()
    return {"status": "account_deleted", "user_id": user_id, "evidence_files_removed": len(ev_rows)}
