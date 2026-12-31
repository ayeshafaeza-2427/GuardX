from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.security import get_current_user, get_optional_user
from app.models.entities import AuditLog, CommunityIncident, IncidentVerification, User
from app.schemas.domains import IncidentCreateRequest, IncidentResponse, IncidentUpdateRequest

router = APIRouter(prefix="/incidents", tags=["Community Incidents"])


def _to_response(inc: CommunityIncident, verified_ids: set[str]) -> IncidentResponse:
    return IncidentResponse(
        id=inc.id,
        title=inc.title,
        location_label=inc.location_label,
        category=inc.category,
        severity=inc.severity,
        description=inc.description,
        latitude=inc.latitude,
        longitude=inc.longitude,
        reporter_id=inc.reporter_id,
        reporter_label=inc.reporter_label,
        verified_count=inc.verified_count,
        moderation_status=inc.moderation_status,
        user_has_verified=inc.id in verified_ids,
        created_at=inc.created_at,
        updated_at=inc.updated_at,
    )


@router.get("", response_model=list[IncidentResponse])
async def list_incidents(
    category: str | None = Query(default=None),
    severity: str | None = Query(default=None),
    status_filter: str | None = Query(default=None, alias="status"),
    q: str | None = Query(default=None, max_length=120),
    limit: int = Query(default=50, ge=1, le=100),
    user: User | None = Depends(get_optional_user),
    db: Session = Depends(get_db),
) -> list[IncidentResponse]:
    stmt = select(CommunityIncident).order_by(CommunityIncident.created_at.desc()).limit(limit)
    if category and category != "All":
        stmt = stmt.where(CommunityIncident.category == category)
    if severity and severity != "All":
        stmt = stmt.where(CommunityIncident.severity == severity)
    if status_filter and status_filter != "All":
        stmt = stmt.where(CommunityIncident.moderation_status == status_filter)
    if q and q.strip():
        like = f"%{q.strip()}%"
        stmt = stmt.where(
            or_(
                CommunityIncident.title.ilike(like),
                CommunityIncident.location_label.ilike(like),
                CommunityIncident.description.ilike(like),
            )
        )

    rows = list(db.scalars(stmt).all())
    verified_ids: set[str] = set()
    if user and rows:
        ids = [r.id for r in rows]
        verified_ids = set(
            db.scalars(
                select(IncidentVerification.incident_id).where(
                    IncidentVerification.user_id == user.id,
                    IncidentVerification.incident_id.in_(ids),
                )
            ).all()
        )
    return [_to_response(r, verified_ids) for r in rows]


@router.post("", response_model=IncidentResponse, status_code=status.HTTP_201_CREATED)
async def create_incident(
    body: IncidentCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> IncidentResponse:
    reporter_name = user.profile.full_name if user.profile else "GuardX Member"
    inc = CommunityIncident(
        reporter_id=user.id,
        reporter_label=reporter_name,
        title=body.title.strip(),
        location_label=body.location_label.strip(),
        category=body.category.strip(),
        severity=body.severity,
        description=body.description.strip(),
        latitude=body.latitude,
        longitude=body.longitude,
        verified_count=1,
        moderation_status="under_review",
    )
    db.add(inc)
    db.flush()
    db.add(IncidentVerification(incident_id=inc.id, user_id=user.id))
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="incident.create",
            resource_type="community_incident",
            resource_id=inc.id,
            details_json={"category": inc.category, "severity": inc.severity},
        )
    )
    db.commit()
    db.refresh(inc)
    return _to_response(inc, {inc.id})


@router.get("/{incident_id}", response_model=IncidentResponse)
async def get_incident(
    incident_id: str,
    user: User | None = Depends(get_optional_user),
    db: Session = Depends(get_db),
) -> IncidentResponse:
    inc = db.get(CommunityIncident, incident_id)
    if inc is None:
        raise HTTPException(status_code=404, detail="Safety report not found.")
    verified_ids: set[str] = set()
    if user:
        exists = db.scalar(
            select(IncidentVerification).where(
                IncidentVerification.incident_id == inc.id, IncidentVerification.user_id == user.id
            )
        )
        if exists:
            verified_ids.add(inc.id)
    return _to_response(inc, verified_ids)


@router.patch("/{incident_id}", response_model=IncidentResponse)
async def update_incident(
    incident_id: str,
    body: IncidentUpdateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> IncidentResponse:
    inc = db.get(CommunityIncident, incident_id)
    if inc is None:
        raise HTTPException(status_code=404, detail="Safety report not found.")
    role_name = user.role.name if user.role else "user"
    if inc.reporter_id != user.id and role_name not in {"admin", "responder"}:
        raise HTTPException(status_code=403, detail="Only the reporter or a moderator can update this report.")

    if body.title is not None:
        inc.title = body.title.strip()
    if body.description is not None:
        inc.description = body.description.strip()
    if body.severity is not None:
        inc.severity = body.severity
    if body.moderation_status is not None:
        inc.moderation_status = body.moderation_status

    db.commit()
    db.refresh(inc)
    return _to_response(inc, set())


@router.post("/{incident_id}/verify", response_model=IncidentResponse)
async def verify_incident(
    incident_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> IncidentResponse:
    inc = db.get(CommunityIncident, incident_id)
    if inc is None:
        raise HTTPException(status_code=404, detail="Safety report not found.")

    existing = db.scalar(
        select(IncidentVerification).where(
            IncidentVerification.incident_id == inc.id, IncidentVerification.user_id == user.id
        )
    )
    if existing is None:
        db.add(IncidentVerification(incident_id=inc.id, user_id=user.id))
        inc.verified_count += 1
        if inc.verified_count >= 2 and inc.moderation_status == "under_review":
            inc.moderation_status = "verified"
        db.commit()
        db.refresh(inc)
    return _to_response(inc, {inc.id})


@router.delete("/{incident_id}")
async def delete_incident(
    incident_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    inc = db.get(CommunityIncident, incident_id)
    if inc is None:
        raise HTTPException(status_code=404, detail="Safety report not found.")
    role_name = user.role.name if user.role else "user"
    if inc.reporter_id != user.id and role_name not in {"admin", "responder"}:
        raise HTTPException(status_code=403, detail="Not authorized to delete this safety report.")
    db.delete(inc)
    db.commit()
    return {"status": "deleted", "id": incident_id}


@router.post("/{incident_id}/flag")
async def flag_incident_abuse(
    incident_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    """Allows community members to flag spam or abusive safety reports for moderator review."""
    inc = db.get(CommunityIncident, incident_id)
    if inc is None:
        raise HTTPException(status_code=404, detail="Safety report not found.")
    inc.moderation_status = "flagged"
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="incident.flag",
            resource_type="community_incident",
            resource_id=inc.id,
            details_json={},
        )
    )
    db.commit()
    return {"id": inc.id, "moderation_status": "flagged"}
