from __future__ import annotations

import secrets
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, Request, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.database import get_db
from app.core.rate_limit import rate_limit_dependency
from app.core.security import (
    create_access_token,
    generate_opaque_token,
    get_current_session_and_user,
    hash_opaque_token,
    hash_password,
    verify_password,
)
from app.models.entities import (
    AuditLog,
    OtpChallenge,
    PasswordResetToken,
    Profile,
    Role,
    SafetyPreference,
    User,
    UserSession,
)
from app.schemas.domains import (
    AuthTokenResponse,
    LoginRequest,
    RefreshRequest,
    RegisterRequest,
    SessionInfoResponse,
    UserSummary,
)
from app.services.notifications import notification_service

settings = get_settings()
router = APIRouter(prefix="/auth", tags=["Authentication"])


class OtpRequestBody(BaseModel):
    phone: str = Field(..., min_length=7, max_length=24)
    full_name: str | None = Field(default=None, max_length=120)
    purpose: str = Field(default="login", pattern="^(login|verify)$")


class OtpVerifyBody(BaseModel):
    phone: str = Field(..., min_length=7, max_length=24)
    code: str = Field(..., min_length=4, max_length=8)
    full_name: str | None = Field(default=None, max_length=120)


class RecoveryRequestBody(BaseModel):
    email: str = Field(..., min_length=5, max_length=255)


class RecoveryConfirmBody(BaseModel):
    token: str = Field(..., min_length=16, max_length=256)
    new_password: str = Field(..., min_length=8, max_length=128)


def _ensure_role(db: Session, name: str = "user") -> Role:
    role = db.scalar(select(Role).where(Role.name == name))
    if role is None:
        role = Role(name=name, description=f"GuardX {name} role")
        db.add(role)
        db.commit()
        db.refresh(role)
    return role


def _to_user_summary(user: User) -> UserSummary:
    profile = user.profile
    return UserSummary(
        id=user.id,
        email=user.email,
        full_name=profile.full_name if profile else user.email.split("@")[0],
        phone=profile.phone if profile else None,
        role=user.role.name if user.role else "user",
        preferred_language=profile.preferred_language if profile else "en",
        safety_mode=profile.safety_mode if profile else "standard",
        home_city=profile.home_city if profile else None,
        is_verified=user.is_verified,
        created_at=user.created_at,
    )


def _create_session(db: Session, user: User, request: Request) -> AuthTokenResponse:
    role_name = user.role.name if user.role else "user"
    access_token, jti, _access_exp = create_access_token(subject=user.id, role=role_name)
    raw_refresh = generate_opaque_token(32)
    refresh_exp = datetime.now(timezone.utc) + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS)

    session_obj = UserSession(
        user_id=user.id,
        access_jti=jti,
        refresh_token_hash=hash_opaque_token(raw_refresh),
        user_agent=(request.headers.get("user-agent") or "")[:250] or None,
        ip_address=request.client.host if request.client else None,
        expires_at=refresh_exp,
        revoked=False,
    )
    db.add(session_obj)
    db.commit()
    db.refresh(session_obj)

    return AuthTokenResponse(
        access_token=access_token,
        refresh_token=raw_refresh,
        expires_at=refresh_exp,
        user=_to_user_summary(user),
    )


@router.post(
    "/register",
    response_model=AuthTokenResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(rate_limit_dependency("auth_register", max_requests=20 if settings.GUARDX_ENV == "production" else 200, window_seconds=60))],
)
async def register(body: RegisterRequest, request: Request, db: Session = Depends(get_db)) -> AuthTokenResponse:
    email_norm = body.email.strip().lower()
    if "@" not in email_norm or "." not in email_norm.split("@")[-1]:
        raise HTTPException(status_code=400, detail="Please provide a valid email address.")

    existing = db.scalar(select(User).where(User.email == email_norm))
    if existing is not None:
        raise HTTPException(status_code=409, detail="An account with this email already exists.")

    role = _ensure_role(db, "user")
    user = User(
        email=email_norm,
        password_hash=hash_password(body.password),
        is_active=True,
        is_verified=False,
        role_id=role.id,
    )
    db.add(user)
    db.flush()

    db.add(
        Profile(
            user_id=user.id,
            full_name=body.full_name.strip(),
            phone=body.phone.strip() if body.phone else None,
            preferred_language="en",
            safety_mode="standard",
        )
    )
    db.add(SafetyPreference(user_id=user.id))
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="auth.register",
            resource_type="user",
            resource_id=user.id,
            details_json={"email": email_norm},
        )
    )
    db.commit()
    db.refresh(user)
    return _create_session(db, user, request)


@router.post(
    "/login",
    response_model=AuthTokenResponse,
    dependencies=[Depends(rate_limit_dependency("auth_login", max_requests=25 if settings.GUARDX_ENV == "production" else 200, window_seconds=60))],
)
async def login(body: LoginRequest, request: Request, db: Session = Depends(get_db)) -> AuthTokenResponse:
    email_norm = body.email.strip().lower()
    user = db.scalar(select(User).where(User.email == email_norm))
    if user is None or not verify_password(body.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid email or password.")
    if not user.is_active:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="This account is deactivated.")

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="auth.login",
            resource_type="user",
            resource_id=user.id,
            details_json={},
        )
    )
    db.commit()
    return _create_session(db, user, request)


@router.post("/refresh", response_model=AuthTokenResponse)
async def refresh_session(body: RefreshRequest, request: Request, db: Session = Depends(get_db)) -> AuthTokenResponse:
    token_hash = hash_opaque_token(body.refresh_token)
    session_obj = db.scalar(select(UserSession).where(UserSession.refresh_token_hash == token_hash))
    if session_obj is None or session_obj.revoked:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or revoked refresh token.")
    exp = session_obj.expires_at
    if exp.tzinfo is None:
        exp = exp.replace(tzinfo=timezone.utc)
    if exp <= datetime.now(timezone.utc):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Refresh token expired.")

    user = db.get(User, session_obj.user_id)
    if user is None or not user.is_active:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User account unavailable.")

    # Rotate session on refresh
    session_obj.revoked = True
    session_obj.revoked_at = datetime.now(timezone.utc)
    db.commit()
    return _create_session(db, user, request)


@router.post("/logout")
async def logout(
    pair: tuple[User, UserSession] = Depends(get_current_session_and_user),
    db: Session = Depends(get_db),
) -> dict:
    user, session_obj = pair
    session_obj.revoked = True
    session_obj.revoked_at = datetime.now(timezone.utc)
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="auth.logout",
            resource_type="user_session",
            resource_id=session_obj.id,
            details_json={},
        )
    )
    db.commit()
    return {"status": "logged_out", "session_id": session_obj.id}


@router.post("/logout-all")
async def logout_all(
    pair: tuple[User, UserSession] = Depends(get_current_session_and_user),
    db: Session = Depends(get_db),
) -> dict:
    user, _current = pair
    sessions = list(
        db.scalars(select(UserSession).where(UserSession.user_id == user.id, UserSession.revoked.is_(False))).all()
    )
    now = datetime.now(timezone.utc)
    for s in sessions:
        s.revoked = True
        s.revoked_at = now
    db.commit()
    return {"status": "all_sessions_revoked", "revoked_count": len(sessions)}


@router.get("/me", response_model=UserSummary)
async def get_me(pair: tuple[User, UserSession] = Depends(get_current_session_and_user)) -> UserSummary:
    user, _session = pair
    return _to_user_summary(user)


@router.get("/sessions", response_model=list[SessionInfoResponse])
async def list_sessions(
    pair: tuple[User, UserSession] = Depends(get_current_session_and_user),
    db: Session = Depends(get_db),
) -> list[SessionInfoResponse]:
    user, current_session = pair
    rows = list(
        db.scalars(
            select(UserSession).where(UserSession.user_id == user.id).order_by(UserSession.created_at.desc()).limit(20)
        ).all()
    )
    return [
        SessionInfoResponse(
            id=s.id,
            user_agent=s.user_agent,
            ip_address=s.ip_address,
            created_at=s.created_at,
            expires_at=s.expires_at,
            revoked=s.revoked,
            is_current=s.id == current_session.id,
        )
        for s in rows
    ]


def _normalize_phone(phone: str) -> str:
    cleaned = "".join(ch for ch in phone.strip() if ch.isdigit() or ch == "+")
    if len(cleaned) < 7:
        raise HTTPException(status_code=400, detail="Please enter a valid phone number.")
    return cleaned


@router.post(
    "/otp/request",
    dependencies=[Depends(rate_limit_dependency("auth_otp_request", max_requests=8, window_seconds=60))],
)
async def request_phone_otp(body: OtpRequestBody, db: Session = Depends(get_db)) -> dict:
    phone = _normalize_phone(body.phone)
    otp_code = f"{secrets.randbelow(900000) + 100000}"
    expires_at = datetime.now(timezone.utc) + timedelta(minutes=10)

    profile = db.scalar(select(Profile).where(Profile.phone == phone))
    user_id = profile.user_id if profile else None

    challenge = OtpChallenge(
        user_id=user_id,
        phone=phone,
        purpose=body.purpose,
        code_hash=hash_opaque_token(f"{phone}:{otp_code}"),
        attempts=0,
        expires_at=expires_at,
        consumed=False,
    )
    db.add(challenge)
    db.commit()

    # Honest dispatch: only sends real SMS when Twilio credentials are configured
    provider = settings.NOTIFICATION_PROVIDER.lower().strip()
    if provider == "twilio" and settings.TWILIO_ACCOUNT_SID and settings.TWILIO_AUTH_TOKEN and settings.TWILIO_FROM_NUMBER:
        res = await notification_service._send_twilio(
            contact_name=phone,
            phone=phone,
            message_body=f"Your GuardX verification code is {otp_code}. It expires in 10 minutes. Do not share it.",
        )
        delivery_status = res.delivery_status
        msg = (
            "OTP sent via SMS."
            if delivery_status == "sent"
            else "OTP created, but SMS provider failed to deliver. Please check Twilio configuration."
        )
    else:
        delivery_status = "provider_unconfigured"
        msg = (
            "OTP challenge created, but external SMS OTP delivery is not configured yet "
            "(configure Twilio credentials in backend/.env to deliver real SMS OTPs)."
        )

    return {
        "phone": phone,
        "delivery_status": delivery_status,
        "expires_at": expires_at.isoformat(),
        "message": msg,
    }


@router.post(
    "/otp/verify",
    response_model=AuthTokenResponse,
    dependencies=[Depends(rate_limit_dependency("auth_otp_verify", max_requests=15, window_seconds=60))],
)
async def verify_phone_otp(body: OtpVerifyBody, request: Request, db: Session = Depends(get_db)) -> AuthTokenResponse:
    phone = _normalize_phone(body.phone)
    challenge = db.scalar(
        select(OtpChallenge)
        .where(OtpChallenge.phone == phone, OtpChallenge.consumed.is_(False))
        .order_by(OtpChallenge.created_at.desc())
    )
    if challenge is None:
        raise HTTPException(status_code=400, detail="No active OTP challenge found for this phone number.")
    exp = challenge.expires_at
    if exp.tzinfo is None:
        exp = exp.replace(tzinfo=timezone.utc)
    if exp <= datetime.now(timezone.utc):
        raise HTTPException(status_code=400, detail="OTP has expired. Please request a new code.")
    if challenge.attempts >= 5:
        raise HTTPException(status_code=429, detail="Too many invalid attempts. Request a new OTP.")

    expected = hash_opaque_token(f"{phone}:{body.code.strip()}")
    if not secrets.compare_digest(challenge.code_hash, expected):
        challenge.attempts += 1
        db.commit()
        raise HTTPException(status_code=401, detail="Invalid OTP code.")

    challenge.consumed = True
    profile = db.scalar(select(Profile).where(Profile.phone == phone))
    user = db.get(User, profile.user_id) if profile else None
    if user is None:
        role = _ensure_role(db, "user")
        pseudo_email = f"phone_{phone.replace('+', '')}@phone.guardx.local"
        existing = db.scalar(select(User).where(User.email == pseudo_email))
        if existing is not None:
            user = existing
        else:
            user = User(
                email=pseudo_email,
                password_hash=hash_password(generate_opaque_token(24)),
                is_active=True,
                is_verified=True,
                role_id=role.id,
            )
            db.add(user)
            db.flush()
            db.add(
                Profile(
                    user_id=user.id,
                    full_name=(body.full_name or "GuardX Member").strip()[:120],
                    phone=phone,
                    preferred_language="en",
                    safety_mode="standard",
                )
            )
            db.add(SafetyPreference(user_id=user.id, sos_hold_seconds=0, cancel_countdown_seconds=0))
    else:
        user.is_verified = True

    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="auth.otp_login",
            resource_type="user",
            resource_id=user.id,
            details_json={"phone_suffix": phone[-4:]},
        )
    )
    db.commit()
    db.refresh(user)
    return _create_session(db, user, request)


@router.post(
    "/recovery/request",
    dependencies=[Depends(rate_limit_dependency("auth_recovery_request", max_requests=8, window_seconds=60))],
)
async def request_password_recovery(body: RecoveryRequestBody, db: Session = Depends(get_db)) -> dict:
    email_norm = body.email.strip().lower()
    user = db.scalar(select(User).where(User.email == email_norm))
    if user is not None:
        raw_token = generate_opaque_token(24)
        exp = datetime.now(timezone.utc) + timedelta(minutes=30)
        db.add(
            PasswordResetToken(
                user_id=user.id,
                token_hash=hash_opaque_token(raw_token),
                expires_at=exp,
                consumed=False,
            )
        )
        db.commit()
        smtp_ready = bool(settings.SMTP_HOST and settings.SMTP_FROM_EMAIL)
        if smtp_ready:
            notification_service._send_smtp(
                event_id="RECOVERY",
                contact_name=email_norm,
                email=email_norm,
                message_body=(
                    "Use this GuardX recovery token within 30 minutes to reset your password:\n\n"
                    f"{raw_token}\n\nIf you did not request this, ignore this message."
                ),
            )
            return {
                "delivery_status": "sent",
                "message": "If an account exists for that email, a password recovery message was sent.",
            }
        return {
            "delivery_status": "provider_unconfigured",
            "message": (
                "Recovery token created, but SMTP email delivery is not configured on this server. "
                "Add SMTP_* variables in backend/.env to enable real email recovery."
            ),
        }
    return {
        "delivery_status": "processed",
        "message": "If an account exists for that email, recovery instructions have been processed.",
    }


@router.post(
    "/recovery/confirm",
    dependencies=[Depends(rate_limit_dependency("auth_recovery_confirm", max_requests=10, window_seconds=60))],
)
async def confirm_password_recovery(body: RecoveryConfirmBody, db: Session = Depends(get_db)) -> dict:
    token_hash = hash_opaque_token(body.token.strip())
    rec = db.scalar(
        select(PasswordResetToken).where(
            PasswordResetToken.token_hash == token_hash,
            PasswordResetToken.consumed.is_(False),
        )
    )
    if rec is None:
        raise HTTPException(status_code=400, detail="Invalid or already-used recovery token.")
    exp = rec.expires_at
    if exp.tzinfo is None:
        exp = exp.replace(tzinfo=timezone.utc)
    if exp <= datetime.now(timezone.utc):
        raise HTTPException(status_code=400, detail="Recovery token has expired.")

    user = db.get(User, rec.user_id)
    if user is None:
        raise HTTPException(status_code=404, detail="User account not found.")

    user.password_hash = hash_password(body.new_password)
    rec.consumed = True
    # Revoke active sessions after password reset
    sessions = list(
        db.scalars(select(UserSession).where(UserSession.user_id == user.id, UserSession.revoked.is_(False))).all()
    )
    now = datetime.now(timezone.utc)
    for s in sessions:
        s.revoked = True
        s.revoked_at = now
    db.commit()
    return {"status": "password_reset", "revoked_sessions": len(sessions)}
