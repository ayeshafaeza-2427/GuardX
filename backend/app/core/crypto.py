from __future__ import annotations

import base64
import hashlib

from cryptography.fernet import Fernet, InvalidToken

from app.core.config import get_settings
from app.core.logging import logger


def _get_fernet() -> Fernet:
    """Resolve authenticated encryption key from environment.

    In production, always set EVIDENCE_ENCRYPTION_KEY to a dedicated Fernet key
    generated via `python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"`.
    In local dev, derives a deterministic Fernet key from SECRET_KEY and logs a notice.
    """
    settings = get_settings()
    raw = settings.EVIDENCE_ENCRYPTION_KEY.strip()
    if raw:
        return Fernet(raw.encode("utf-8"))
    if settings.GUARDX_ENV.lower() == "production":
        raise RuntimeError("EVIDENCE_ENCRYPTION_KEY must be set in production.")
    logger.debug("EVIDENCE_ENCRYPTION_KEY not set; using dev-only key derived from SECRET_KEY.")
    derived = base64.urlsafe_b64encode(hashlib.sha256(settings.SECRET_KEY.encode("utf-8")).digest())
    return Fernet(derived)


def encrypt_bytes(data: bytes) -> bytes:
    return _get_fernet().encrypt(data)


def decrypt_bytes(token: bytes) -> bytes:
    try:
        return _get_fernet().decrypt(token)
    except InvalidToken as exc:
        raise ValueError("Unable to decrypt evidence file (invalid key or corrupted ciphertext).") from exc
