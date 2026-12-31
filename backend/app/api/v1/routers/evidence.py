from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, File, Form, HTTPException, Response, UploadFile, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.crypto import decrypt_bytes, encrypt_bytes
from app.core.database import get_db
from app.core.security import get_current_user
from app.models.entities import AuditLog, EvidenceRecord, User

settings = get_settings()
router = APIRouter(prefix="/evidence", tags=["Evidence Vault"])

ALLOWED_CONTENT_TYPES = {
    "audio/mpeg",
    "audio/wav",
    "audio/webm",
    "audio/ogg",
    "audio/mp4",
    "audio/m4a",
    "audio/aac",
    "audio/x-m4a",
    "video/mp4",
    "video/webm",
    "video/quicktime",
    "video/3gpp",
    "image/jpeg",
    "image/png",
    "image/webp",
    "application/pdf",
    "text/plain",
    "application/json",
}


def _storage_root():
    from pathlib import Path

    root = Path(settings.EVIDENCE_STORAGE_DIR).resolve()
    root.mkdir(parents=True, exist_ok=True)
    return root


def _safe_path(storage_key: str):
    from pathlib import Path

    root = _storage_root()
    candidate = (root / Path(storage_key).name).resolve()
    if candidate.parent != root:
        raise HTTPException(status_code=400, detail="Invalid storage key.")
    return candidate


def _serialize(rec: EvidenceRecord) -> dict:
    return {
        "id": rec.id,
        "title": rec.title,
        "media_type": rec.media_type,
        "original_filename": rec.original_filename,
        "content_type": rec.content_type,
        "size_bytes": rec.size_bytes,
        "notes": rec.notes,
        "event_id": rec.event_id,
        "sha256_hash": rec.sha256_hash,
        "is_encrypted": rec.is_encrypted,
        "shared_with": rec.shared_with_json,
        "download_path": f"/api/v1/evidence/{rec.id}/download",
        "created_at": rec.created_at.isoformat(),
        "updated_at": rec.updated_at.isoformat(),
    }


@router.get("")
async def list_evidence(
    event_id: str | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    stmt = select(EvidenceRecord).where(EvidenceRecord.user_id == user.id)
    if event_id:
        stmt = stmt.where(EvidenceRecord.event_id == event_id)
    rows = list(db.scalars(stmt.order_by(EvidenceRecord.created_at.desc())).all())
    return [_serialize(r) for r in rows]


@router.post("/upload", status_code=status.HTTP_201_CREATED)
async def upload_evidence(
    file: UploadFile = File(...),
    title: str = Form(...),
    media_type: str = Form("note"),
    notes: str = Form(""),
    event_id: str = Form(""),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    import hashlib
    import uuid
    from pathlib import Path

    clean_title = title.strip()
    if len(clean_title) < 2:
        raise HTTPException(status_code=400, detail="Title must be at least 2 characters.")
    if media_type not in {"audio", "photo", "video", "telemetry", "note", "document"}:
        raise HTTPException(status_code=400, detail="Unsupported media_type.")

    content_type = (file.content_type or "application/octet-stream").lower().split(";")[0].strip()
    if content_type not in ALLOWED_CONTENT_TYPES:
        raise HTTPException(
            status_code=415,
            detail=f"File type '{content_type}' is not allowed in the Evidence Vault.",
        )

    raw_bytes = await file.read()
    if len(raw_bytes) == 0:
        raise HTTPException(status_code=400, detail="Uploaded file is empty.")
    if len(raw_bytes) > settings.MAX_EVIDENCE_BYTES:
        raise HTTPException(
            status_code=413,
            detail=f"File exceeds maximum allowed size of {settings.MAX_EVIDENCE_BYTES // (1024 * 1024)} MB.",
        )

    sha256_hex = hashlib.sha256(raw_bytes).hexdigest()
    encrypted_bytes = encrypt_bytes(raw_bytes)
    storage_key = f"{uuid.uuid4().hex}.vault.enc"
    target = _safe_path(storage_key)
    target.write_bytes(encrypted_bytes)

    safe_filename = Path(file.filename or "evidence.bin").name[:200]
    rec = EvidenceRecord(
        user_id=user.id,
        event_id=event_id.strip() or None,
        title=clean_title[:180],
        media_type=media_type,
        original_filename=safe_filename,
        content_type=content_type,
        size_bytes=len(raw_bytes),
        notes=notes.strip()[:1000] or None,
        storage_key=storage_key,
        sha256_hash=sha256_hex,
        is_encrypted=True,
        shared_with_json=[],
    )
    db.add(rec)
    db.flush()
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="evidence.upload",
            resource_type="evidence_record",
            resource_id=rec.id,
            details_json={"size_bytes": len(raw_bytes), "content_type": content_type, "encrypted": True},
        )
    )
    db.commit()
    db.refresh(rec)
    return _serialize(rec)


@router.get("/{record_id}")
async def get_evidence_metadata(
    record_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    rec = db.get(EvidenceRecord, record_id)
    if rec is None or rec.user_id != user.id:
        raise HTTPException(status_code=404, detail="Evidence record not found.")
    return _serialize(rec)


@router.get("/{record_id}/download")
async def download_evidence(
    record_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    rec = db.get(EvidenceRecord, record_id)
    if rec is None or rec.user_id != user.id:
        raise HTTPException(status_code=404, detail="Evidence record not found.")
    target = _safe_path(rec.storage_key)
    if not target.exists():
        raise HTTPException(status_code=404, detail="Stored evidence file is missing.")
    stored = target.read_bytes()
    payload = decrypt_bytes(stored) if rec.is_encrypted else stored
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="evidence.download",
            resource_type="evidence_record",
            resource_id=rec.id,
            details_json={},
        )
    )
    db.commit()
    return Response(
        content=payload,
        media_type=rec.content_type,
        headers={
            "Content-Disposition": f'attachment; filename="{rec.original_filename}"',
            "Cache-Control": "no-store",
            "X-Content-Type-Options": "nosniff",
        },
    )


@router.delete("/{record_id}")
async def delete_evidence(
    record_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    rec = db.get(EvidenceRecord, record_id)
    if rec is None or rec.user_id != user.id:
        raise HTTPException(status_code=404, detail="Evidence record not found.")
    target = _safe_path(rec.storage_key)
    if target.exists():
        target.unlink()
    db.delete(rec)
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="evidence.delete",
            resource_type="evidence_record",
            resource_id=record_id,
            details_json={},
        )
    )
    db.commit()
    return {"status": "deleted", "id": record_id}
