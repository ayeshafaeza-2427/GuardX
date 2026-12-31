from __future__ import annotations

from datetime import datetime

from pydantic import BaseModel, Field


# ── Authentication & Sessions ─────────────────────────────────────────────────
class LoginRequest(BaseModel):
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=6, max_length=128)


class RegisterRequest(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=120)
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=6, max_length=128)
    phone: str | None = Field(default=None, max_length=32)


class RefreshRequest(BaseModel):
    refresh_token: str = Field(..., min_length=16)


class UserSummary(BaseModel):
    id: str
    email: str
    full_name: str
    phone: str | None = None
    role: str
    preferred_language: str
    safety_mode: str
    home_city: str | None = None
    is_verified: bool
    created_at: datetime


class AuthTokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_at: datetime
    user: UserSummary


class SessionInfoResponse(BaseModel):
    id: str
    user_agent: str | None
    ip_address: str | None
    created_at: datetime
    expires_at: datetime
    revoked: bool
    is_current: bool = False


class ProfileUpdateRequest(BaseModel):
    full_name: str | None = Field(default=None, min_length=2, max_length=120)
    phone: str | None = Field(default=None, max_length=32)
    preferred_language: str | None = Field(default=None, pattern="^(en|hi|te|ur)$")
    safety_mode: str | None = Field(default=None, pattern="^(standard|campus|solo|night|elderly)$")
    home_city: str | None = Field(default=None, max_length=120)


class MedicalProfileUpdateRequest(BaseModel):
    blood_type: str | None = Field(default=None, max_length=8)
    allergies: list[str] = Field(default_factory=list)
    conditions: list[str] = Field(default_factory=list)
    medications: list[str] = Field(default_factory=list)
    organ_donor: bool = False
    emergency_notes: str | None = Field(default=None, max_length=1000)
    primary_physician: str | None = Field(default=None, max_length=160)
    share_on_sos_consent: bool = False
    qr_visible_consent: bool = False


# ── Emergency Contacts CRUD ───────────────────────────────────────────────────
class ContactCreateRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    relationship_label: str = Field(default="Trusted Contact", min_length=2, max_length=64)
    phone: str = Field(..., min_length=7, max_length=32)
    email: str | None = Field(default=None, max_length=255)
    priority: int = Field(default=1, ge=1, le=20)
    sms_enabled: bool = True
    push_enabled: bool = True


class ContactUpdateRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=120)
    relationship_label: str | None = Field(default=None, min_length=2, max_length=64)
    phone: str | None = Field(default=None, min_length=7, max_length=32)
    email: str | None = Field(default=None, max_length=255)
    priority: int | None = Field(default=None, ge=1, le=20)
    sms_enabled: bool | None = None
    push_enabled: bool | None = None


class ContactResponse(BaseModel):
    id: str
    name: str
    relationship_label: str
    phone: str
    email: str | None
    priority: int
    sms_enabled: bool
    push_enabled: bool
    is_verified: bool
    created_at: datetime
    updated_at: datetime


# ── SOS Lifecycle ─────────────────────────────────────────────────────────────
class SosTriggerRequest(BaseModel):
    mode: str = Field(default="standard", pattern="^(standard|silent|voice|shake|offline_sms)$")
    location_permission_granted: bool = False
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    accuracy_meters: float | None = Field(default=None, ge=0)
    location_label: str | None = Field(default=None, max_length=255)
    trigger_notes: str | None = Field(default=None, max_length=500)
    is_simulated: bool = True
    share_duration_minutes: int = Field(default=60, ge=5, le=1440)


class SosActionRequest(BaseModel):
    notes: str | None = Field(default=None, max_length=500)


class SosAcknowledgeRequest(BaseModel):
    acknowledged_by: str = Field(..., min_length=2, max_length=120)
    actor_type: str = Field(default="contact", pattern="^(contact|guardian|responder|user)$")
    note: str | None = Field(default=None, max_length=255)


class NotificationRecordResponse(BaseModel):
    id: str
    layer: int
    recipient_label: str
    channel: str
    provider_name: str
    delivery_status: str
    provider_message: str | None
    is_simulated: bool
    sent_at: datetime | None
    created_at: datetime


class AcknowledgmentResponse(BaseModel):
    id: str
    acknowledged_by: str
    actor_type: str
    note: str | None
    created_at: datetime


class SosEventResponse(BaseModel):
    id: str
    mode: str
    status: str
    is_simulated: bool
    location_permission_granted: bool
    latitude: float | None
    longitude: float | None
    accuracy_meters: float | None
    location_label: str | None
    trigger_notes: str | None
    resolution_notes: str | None
    share_url: str | None = None
    share_expires_at: datetime | None = None
    created_at: datetime
    updated_at: datetime
    cancelled_at: datetime | None
    resolved_at: datetime | None
    notifications: list[NotificationRecordResponse] = Field(default_factory=list)
    acknowledgments: list[AcknowledgmentResponse] = Field(default_factory=list)


# ── Live Location Sharing ─────────────────────────────────────────────────────
class LocationShareCreateRequest(BaseModel):
    recipient_label: str = Field(..., min_length=2, max_length=120)
    duration_minutes: int = Field(default=60, ge=5, le=1440)
    permission_granted: bool = True
    sos_event_id: str | None = None
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    accuracy_meters: float | None = Field(default=None, ge=0)


class LocationPingRequest(BaseModel):
    share_id: str | None = None
    sos_event_id: str | None = None
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    accuracy_meters: float | None = Field(default=None, ge=0)
    heading: float | None = None
    speed_mps: float | None = Field(default=None, ge=0)
    battery_percent: int | None = Field(default=None, ge=0, le=100)


class LocationShareResponse(BaseModel):
    id: str
    recipient_label: str
    sos_event_id: str | None
    permission_granted: bool
    last_latitude: float | None
    last_longitude: float | None
    last_accuracy_meters: float | None
    last_location_at: datetime | None
    expires_at: datetime
    revoked: bool
    is_active: bool
    share_token: str | None = None
    share_path: str | None = None
    created_at: datetime


# ── Community Safety Reports ──────────────────────────────────────────────────
class IncidentCreateRequest(BaseModel):
    title: str = Field(..., min_length=3, max_length=180)
    location_label: str = Field(..., min_length=2, max_length=255)
    category: str = Field(default="Hazard", max_length=48)
    severity: str = Field(default="Moderate", pattern="^(Low|Moderate|High)$")
    description: str = Field(..., min_length=5, max_length=2000)
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)


class IncidentUpdateRequest(BaseModel):
    title: str | None = Field(default=None, min_length=3, max_length=180)
    description: str | None = Field(default=None, min_length=5, max_length=2000)
    severity: str | None = Field(default=None, pattern="^(Low|Moderate|High)$")
    moderation_status: str | None = Field(default=None, pattern="^(under_review|verified|resolved|flagged)$")


class IncidentResponse(BaseModel):
    id: str
    title: str
    location_label: str
    category: str
    severity: str
    description: str
    latitude: float | None
    longitude: float | None
    reporter_id: str | None
    reporter_label: str
    verified_count: int
    moderation_status: str
    user_has_verified: bool = False
    created_at: datetime
    updated_at: datetime


# ── Phase 3 Stub Request ──────────────────────────────────────────────────────
class CopilotChatRequest(BaseModel):
    message: str = Field(..., min_length=1, max_length=2000)
    language: str = Field(default="en", pattern="^(en|hi|te|ur)$")
