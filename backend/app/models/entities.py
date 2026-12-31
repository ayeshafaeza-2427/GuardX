from __future__ import annotations

from datetime import datetime

from sqlalchemy import (
    Boolean,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    JSON,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.base import TimestampMixin, UUIDPrimaryKeyMixin


# 1. Roles & 2. Permissions & 3. RolePermissions
class Role(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "roles"
    name: Mapped[str] = mapped_column(String(40), unique=True, nullable=False, index=True)
    description: Mapped[str | None] = mapped_column(String(255))
    users: Mapped[list[User]] = relationship("User", back_populates="role")


class Permission(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "permissions"
    code: Mapped[str] = mapped_column(String(80), unique=True, nullable=False, index=True)
    description: Mapped[str | None] = mapped_column(String(255))


class RolePermission(Base):
    __tablename__ = "role_permissions"
    role_id: Mapped[str] = mapped_column(ForeignKey("roles.id", ondelete="CASCADE"), primary_key=True)
    permission_id: Mapped[str] = mapped_column(ForeignKey("permissions.id", ondelete="CASCADE"), primary_key=True)


# 4. Users
class User(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "users"
    email: Mapped[str] = mapped_column(String(255), unique=True, nullable=False, index=True)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    role_id: Mapped[str | None] = mapped_column(ForeignKey("roles.id", ondelete="SET NULL"), index=True)

    role: Mapped[Role | None] = relationship("Role", back_populates="users")
    profile: Mapped[Profile | None] = relationship(
        "Profile", back_populates="user", uselist=False, cascade="all, delete-orphan"
    )
    preferences: Mapped[SafetyPreference | None] = relationship(
        "SafetyPreference", back_populates="user", uselist=False, cascade="all, delete-orphan"
    )
    medical_profile: Mapped[MedicalProfile | None] = relationship(
        "MedicalProfile", back_populates="user", uselist=False, cascade="all, delete-orphan"
    )
    sessions: Mapped[list[UserSession]] = relationship(
        "UserSession", back_populates="user", cascade="all, delete-orphan"
    )
    contacts: Mapped[list[EmergencyContact]] = relationship(
        "EmergencyContact", back_populates="user", cascade="all, delete-orphan"
    )


# 4b. User Sessions (Phase 2 — real server-side revocable sessions)
class UserSession(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "user_sessions"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    access_jti: Mapped[str] = mapped_column(String(64), unique=True, nullable=False, index=True)
    refresh_token_hash: Mapped[str] = mapped_column(String(128), unique=True, nullable=False, index=True)
    user_agent: Mapped[str | None] = mapped_column(String(255))
    ip_address: Mapped[str | None] = mapped_column(String(64))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    revoked: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False, index=True)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    user: Mapped[User] = relationship("User", back_populates="sessions")


# 5. Profiles
class Profile(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "profiles"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True, index=True)
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    phone: Mapped[str | None] = mapped_column(String(32))
    preferred_language: Mapped[str] = mapped_column(String(8), default="en", nullable=False)
    safety_mode: Mapped[str] = mapped_column(String(32), default="standard", nullable=False)
    home_city: Mapped[str | None] = mapped_column(String(120))

    user: Mapped[User] = relationship("User", back_populates="profile")


# 6. Safety Preferences
class SafetyPreference(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "safety_preferences"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True, index=True)
    sos_hold_seconds: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    cancel_countdown_seconds: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    voice_sos_enabled: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    shake_sos_enabled: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    silent_sos_enabled: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    high_contrast: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    theme: Mapped[str] = mapped_column(String(16), default="dark", nullable=False)

    user: Mapped[User] = relationship("User", back_populates="preferences")


# 7. Medical Profiles (protected & consent-gated)
class MedicalProfile(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "medical_profiles"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True, index=True)
    blood_type: Mapped[str | None] = mapped_column(String(8))
    allergies: Mapped[list] = mapped_column(JSON, default=list, nullable=False)
    conditions: Mapped[list] = mapped_column(JSON, default=list, nullable=False)
    medications: Mapped[list] = mapped_column(JSON, default=list, nullable=False)
    organ_donor: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    emergency_notes: Mapped[str | None] = mapped_column(Text)
    primary_physician: Mapped[str | None] = mapped_column(String(160))
    share_on_sos_consent: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    qr_visible_consent: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    user: Mapped[User] = relationship("User", back_populates="medical_profile")


# 8. Consent Records
class ConsentRecord(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "consent_records"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    scope: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    policy_version: Mapped[str] = mapped_column(String(24), default="1.0", nullable=False)
    granted: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    granted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


# 9. Emergency Contacts
class EmergencyContact(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "emergency_contacts"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    relationship_label: Mapped[str] = mapped_column(String(64), default="Trusted Contact", nullable=False)
    phone: Mapped[str] = mapped_column(String(32), nullable=False)
    email: Mapped[str | None] = mapped_column(String(255))
    priority: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    sms_enabled: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    push_enabled: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    user: Mapped[User] = relationship("User", back_populates="contacts")


# 10. Safety Circles & 11. Circle Members
class SafetyCircle(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "safety_circles"
    owner_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    circle_type: Mapped[str] = mapped_column(String(32), default="family", nullable=False)


class CircleMember(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "circle_members"
    __table_args__ = (UniqueConstraint("circle_id", "user_id", name="uq_circle_member"),)
    circle_id: Mapped[str] = mapped_column(ForeignKey("safety_circles.id", ondelete="CASCADE"), index=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    member_role: Mapped[str] = mapped_column(String(32), default="member", nullable=False)
    share_live_location: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)


# 12. Location Sharing Permissions (Phase 2 — expiry, revoke, SOS link, latest point)
class LocationSharingPermission(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "location_sharing_permissions"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    sos_event_id: Mapped[str | None] = mapped_column(
        ForeignKey("emergency_events.id", ondelete="SET NULL"), index=True
    )
    token_hash: Mapped[str] = mapped_column(String(128), unique=True, nullable=False, index=True)
    recipient_label: Mapped[str] = mapped_column(String(120), nullable=False)
    permission_granted: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    last_latitude: Mapped[float | None] = mapped_column(Float)
    last_longitude: Mapped[float | None] = mapped_column(Float)
    last_accuracy_meters: Mapped[float | None] = mapped_column(Float)
    last_location_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    revoked: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False, index=True)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


# 12b. Location Updates (Phase 2 — live breadcrumb history for active shares / SOS)
class LocationUpdate(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "location_updates"
    __table_args__ = (Index("ix_location_updates_coords", "latitude", "longitude"),)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    share_id: Mapped[str | None] = mapped_column(
        ForeignKey("location_sharing_permissions.id", ondelete="CASCADE"), index=True
    )
    sos_event_id: Mapped[str | None] = mapped_column(
        ForeignKey("emergency_events.id", ondelete="SET NULL"), index=True
    )
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    accuracy_meters: Mapped[float | None] = mapped_column(Float)
    heading: Mapped[float | None] = mapped_column(Float)
    speed_mps: Mapped[float | None] = mapped_column(Float)
    battery_percent: Mapped[int | None] = mapped_column(Integer)


# 13. Guardians
class Guardian(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "guardians"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True, index=True)
    badge_code: Mapped[str] = mapped_column(String(32), unique=True, nullable=False)
    kyc_status: Mapped[str] = mapped_column(String(32), default="pending", nullable=False)
    on_duty: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    radius_meters: Mapped[int] = mapped_column(Integer, default=1000, nullable=False)
    last_latitude: Mapped[float | None] = mapped_column(Float)
    last_longitude: Mapped[float | None] = mapped_column(Float)


# 14. Emergency Events (Phase 2 — full incident lifecycle)
class EmergencyEvent(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "emergency_events"
    __table_args__ = (Index("ix_emergency_events_coords", "latitude", "longitude"),)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    mode: Mapped[str] = mapped_column(String(32), default="standard", nullable=False)
    status: Mapped[str] = mapped_column(String(32), default="active", nullable=False, index=True)
    # status values: active | cancelled | resolved
    is_simulated: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    location_permission_granted: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    latitude: Mapped[float | None] = mapped_column(Float)
    longitude: Mapped[float | None] = mapped_column(Float)
    accuracy_meters: Mapped[float | None] = mapped_column(Float)
    location_label: Mapped[str | None] = mapped_column(String(255))
    trigger_notes: Mapped[str | None] = mapped_column(Text)
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    resolved_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    resolution_notes: Mapped[str | None] = mapped_column(Text)

    notifications: Mapped[list[EmergencyNotification]] = relationship(
        "EmergencyNotification", back_populates="event", cascade="all, delete-orphan"
    )
    acknowledgments: Mapped[list[EmergencyAcknowledgment]] = relationship(
        "EmergencyAcknowledgment", back_populates="event", cascade="all, delete-orphan"
    )


# 15. Emergency Notifications (honest provider tracking)
class EmergencyNotification(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "emergency_notifications"
    event_id: Mapped[str] = mapped_column(ForeignKey("emergency_events.id", ondelete="CASCADE"), index=True)
    contact_id: Mapped[str | None] = mapped_column(ForeignKey("emergency_contacts.id", ondelete="SET NULL"))
    layer: Mapped[int] = mapped_column(Integer, nullable=False)
    recipient_label: Mapped[str] = mapped_column(String(120), nullable=False)
    recipient_target: Mapped[str | None] = mapped_column(String(255))
    channel: Mapped[str] = mapped_column(String(32), nullable=False)  # push | sms | email | webhook | dispatch
    provider_name: Mapped[str] = mapped_column(String(48), default="simulated", nullable=False)
    delivery_status: Mapped[str] = mapped_column(String(32), default="pending", nullable=False)
    # delivery_status values: pending | simulated | sent | delivered | failed | acknowledged | skipped
    provider_message: Mapped[str | None] = mapped_column(Text)
    is_simulated: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    sent_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    event: Mapped[EmergencyEvent] = relationship("EmergencyEvent", back_populates="notifications")


# 16. Emergency Acknowledgments
class EmergencyAcknowledgment(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "emergency_acknowledgments"
    event_id: Mapped[str] = mapped_column(ForeignKey("emergency_events.id", ondelete="CASCADE"), index=True)
    acknowledged_by: Mapped[str] = mapped_column(String(120), nullable=False)
    actor_type: Mapped[str] = mapped_column(String(32), nullable=False)  # contact | guardian | responder | user
    note: Mapped[str | None] = mapped_column(String(255))

    event: Mapped[EmergencyEvent] = relationship("EmergencyEvent", back_populates="acknowledgments")


# 17. Response Assignments
class ResponseAssignment(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "response_assignments"
    event_id: Mapped[str] = mapped_column(ForeignKey("emergency_events.id", ondelete="CASCADE"), index=True)
    unit_code: Mapped[str] = mapped_column(String(64), nullable=False)
    responder_user_id: Mapped[str | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))
    eta_seconds: Mapped[int | None] = mapped_column(Integer)
    assignment_status: Mapped[str] = mapped_column(String(32), default="assigned", nullable=False)


# 18. Routes
class Route(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "routes"
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    mode: Mapped[str] = mapped_column(String(32), nullable=False)
    origin_label: Mapped[str] = mapped_column(String(255), nullable=False)
    destination_label: Mapped[str] = mapped_column(String(255), nullable=False)
    safety_score: Mapped[int] = mapped_column(Integer, nullable=False)
    distance_km: Mapped[float] = mapped_column(Float, nullable=False)
    duration_min: Mapped[int] = mapped_column(Integer, nullable=False)
    safe_zone_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    polyline_json: Mapped[list] = mapped_column(JSON, default=list, nullable=False)


# 19. Journeys & 20. Journey Locations
class Journey(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "journeys"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    route_id: Mapped[str | None] = mapped_column(ForeignKey("routes.id", ondelete="SET NULL"))
    status: Mapped[str] = mapped_column(String(32), default="active", nullable=False, index=True)
    deviation_detected: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    origin_label: Mapped[str | None] = mapped_column(String(200))
    destination_label: Mapped[str | None] = mapped_column(String(200))
    destination_lat: Mapped[float | None] = mapped_column(Float)
    destination_lng: Mapped[float | None] = mapped_column(Float)
    expected_arrival_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    share_with_contacts: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    last_battery_percent: Mapped[int | None] = mapped_column(Integer)
    started_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class JourneyLocation(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "journey_locations"
    __table_args__ = (Index("ix_journey_locations_coords", "latitude", "longitude"),)
    journey_id: Mapped[str] = mapped_column(ForeignKey("journeys.id", ondelete="CASCADE"), index=True)
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    accuracy_meters: Mapped[float | None] = mapped_column(Float)
    battery_percent: Mapped[int | None] = mapped_column(Integer)


# 21. Check-Ins
class CheckIn(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "check_ins"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    destination: Mapped[str] = mapped_column(String(255), nullable=False)
    reminder_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    grace_minutes: Mapped[int] = mapped_column(Integer, default=10, nullable=False)
    status: Mapped[str] = mapped_column(String(32), default="scheduled", nullable=False, index=True)
    recurring_days: Mapped[list] = mapped_column(JSON, default=list, nullable=False)


# 22. Safety Resources
class SafetyResource(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "safety_resources"
    __table_args__ = (Index("ix_safety_resources_coords", "latitude", "longitude"),)
    name: Mapped[str] = mapped_column(String(160), nullable=False)
    resource_type: Mapped[str] = mapped_column(String(40), nullable=False, index=True)
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    open_24x7: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    phone: Mapped[str | None] = mapped_column(String(32))


# 23. Risk Assessments
class RiskAssessment(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "risk_assessments"
    user_id: Mapped[str | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"), index=True)
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    score: Mapped[int] = mapped_column(Integer, nullable=False)
    confidence_percent: Mapped[int] = mapped_column(Integer, default=80, nullable=False)
    factors_json: Mapped[list] = mapped_column(JSON, default=list, nullable=False)
    data_source: Mapped[str] = mapped_column(String(32), default="mock", nullable=False)


# 24. Community Incidents (Phase 2 — persistent reporting + verification)
class CommunityIncident(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "community_incidents"
    __table_args__ = (Index("ix_community_incidents_coords", "latitude", "longitude"),)
    reporter_id: Mapped[str | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"), index=True)
    reporter_label: Mapped[str] = mapped_column(String(120), default="Verified Member", nullable=False)
    title: Mapped[str] = mapped_column(String(180), nullable=False)
    location_label: Mapped[str] = mapped_column(String(255), nullable=False)
    category: Mapped[str] = mapped_column(String(48), nullable=False, index=True)
    severity: Mapped[str] = mapped_column(String(24), default="Moderate", nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    latitude: Mapped[float | None] = mapped_column(Float)
    longitude: Mapped[float | None] = mapped_column(Float)
    verified_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    moderation_status: Mapped[str] = mapped_column(String(32), default="under_review", nullable=False, index=True)
    # under_review | verified | resolved | flagged


# 24b. Incident Verifications (prevents duplicate confirmations per user)
class IncidentVerification(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "incident_verifications"
    __table_args__ = (UniqueConstraint("incident_id", "user_id", name="uq_incident_verification"),)
    incident_id: Mapped[str] = mapped_column(ForeignKey("community_incidents.id", ondelete="CASCADE"), index=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)


# 25. Evidence Records (Phase 3 — private file storage metadata)
class EvidenceRecord(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "evidence_records"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    event_id: Mapped[str | None] = mapped_column(ForeignKey("emergency_events.id", ondelete="SET NULL"))
    title: Mapped[str] = mapped_column(String(180), nullable=False)
    media_type: Mapped[str] = mapped_column(String(32), nullable=False)
    original_filename: Mapped[str] = mapped_column(String(255), default="evidence.bin", nullable=False)
    content_type: Mapped[str] = mapped_column(String(120), default="application/octet-stream", nullable=False)
    size_bytes: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    notes: Mapped[str | None] = mapped_column(Text)
    storage_key: Mapped[str] = mapped_column(String(255), nullable=False)
    sha256_hash: Mapped[str] = mapped_column(String(64), nullable=False)
    is_encrypted: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    shared_with_json: Mapped[list] = mapped_column(JSON, default=list, nullable=False)


# 26. Disaster Alerts
class DisasterAlert(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "disaster_alerts"
    title: Mapped[str] = mapped_column(String(180), nullable=False)
    region: Mapped[str] = mapped_column(String(120), nullable=False, index=True)
    severity: Mapped[str] = mapped_column(String(24), default="warning", nullable=False)
    summary: Mapped[str] = mapped_column(Text, nullable=False)
    source: Mapped[str] = mapped_column(String(120), default="Demo Feed", nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)


# 27. AI Conversations & 28. AI Messages
class AIConversation(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "ai_conversations"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    title: Mapped[str] = mapped_column(String(160), default="GuardX Copilot Session", nullable=False)
    language: Mapped[str] = mapped_column(String(8), default="en", nullable=False)


class AIMessage(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "ai_messages"
    conversation_id: Mapped[str] = mapped_column(ForeignKey("ai_conversations.id", ondelete="CASCADE"), index=True)
    sender: Mapped[str] = mapped_column(String(16), nullable=False)
    content: Mapped[str] = mapped_column(Text, nullable=False)
    provider: Mapped[str] = mapped_column(String(32), default="mock", nullable=False)
    metadata_json: Mapped[dict] = mapped_column(JSON, default=dict, nullable=False)


# 29. Audit Logs
class AuditLog(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "audit_logs"
    actor_user_id: Mapped[str | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"), index=True)
    action: Mapped[str] = mapped_column(String(80), nullable=False, index=True)
    resource_type: Mapped[str] = mapped_column(String(64), nullable=False)
    resource_id: Mapped[str | None] = mapped_column(String(64))
    details_json: Mapped[dict] = mapped_column(JSON, default=dict, nullable=False)


# ── Phase 3 Entities ──────────────────────────────────────────────────────────

# 30. Safety Digital Twin (user-consented personalized profile)
class SafetyDigitalTwin(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "safety_digital_twins"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True, index=True)
    consent_granted: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    commute_mode: Mapped[str] = mapped_column(String(32), default="walking", nullable=False)
    typical_travel_window: Mapped[str] = mapped_column(String(48), default="evening", nullable=False)
    travel_solo_frequency: Mapped[str] = mapped_column(String(32), default="often", nullable=False)
    emergency_readiness_level: Mapped[str] = mapped_column(String(32), default="moderate", nullable=False)
    home_safe_zone_label: Mapped[str | None] = mapped_column(String(160))
    preferred_safe_havens: Mapped[list] = mapped_column(JSON, default=list, nullable=False)
    opted_in_factors: Mapped[list] = mapped_column(JSON, default=list, nullable=False)
    notes: Mapped[str | None] = mapped_column(Text)


# 31. Family / Circle Invitations
class CircleInvite(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "circle_invites"
    circle_id: Mapped[str] = mapped_column(ForeignKey("safety_circles.id", ondelete="CASCADE"), index=True)
    invited_by_user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    invitee_email: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    invite_code: Mapped[str] = mapped_column(String(32), unique=True, nullable=False, index=True)
    status: Mapped[str] = mapped_column(String(24), default="pending", nullable=False)  # pending | accepted | revoked
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)


# 32. Community Guardian Assistance Requests
class GuardianRequest(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "guardian_requests"
    __table_args__ = (Index("ix_guardian_requests_coords", "latitude", "longitude"),)
    requester_user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    assigned_guardian_id: Mapped[str | None] = mapped_column(ForeignKey("guardians.id", ondelete="SET NULL"), index=True)
    corridor: Mapped[str] = mapped_column(String(200), nullable=False)
    request_type: Mapped[str] = mapped_column(String(64), default="Escort Request", nullable=False)
    urgency: Mapped[str] = mapped_column(String(16), default="MEDIUM", nullable=False)  # LOW | MEDIUM | HIGH
    summary: Mapped[str] = mapped_column(Text, nullable=False)
    latitude: Mapped[float | None] = mapped_column(Float)
    longitude: Mapped[float | None] = mapped_column(Float)
    status: Mapped[str] = mapped_column(String(24), default="open", nullable=False, index=True)
    # open | accepted | completed | cancelled | reported
    notes: Mapped[str | None] = mapped_column(Text)


# ── Phase 4 Entity ────────────────────────────────────────────────────────────

# 33. Notification Queue (retryable delivery tracking for check-ins & SOS)
class NotificationQueueItem(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "notification_queue"
    user_id: Mapped[str | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"), index=True)
    event_ref: Mapped[str] = mapped_column(String(80), nullable=False, index=True)
    recipient_label: Mapped[str] = mapped_column(String(160), nullable=False)
    phone: Mapped[str | None] = mapped_column(String(32))
    email: Mapped[str | None] = mapped_column(String(255))
    channel: Mapped[str] = mapped_column(String(32), default="sms", nullable=False)
    message_summary: Mapped[str] = mapped_column(Text, nullable=False)
    is_simulated_event: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    status: Mapped[str] = mapped_column(String(24), default="pending", nullable=False, index=True)
    # pending | retrying | sent | simulated | failed
    attempts: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    max_attempts: Mapped[int] = mapped_column(Integer, default=3, nullable=False)
    last_error: Mapped[str | None] = mapped_column(Text)
    next_retry_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    sent_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


# 34. OTP Challenges (Phone OTP login & verification)
class OtpChallenge(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "otp_challenges"
    user_id: Mapped[str | None] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    phone: Mapped[str] = mapped_column(String(32), nullable=False, index=True)
    purpose: Mapped[str] = mapped_column(String(24), default="login", nullable=False)
    code_hash: Mapped[str] = mapped_column(String(128), nullable=False)
    attempts: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    consumed: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False, index=True)


# 35. Password Reset Tokens (Account Recovery)
class PasswordResetToken(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "password_reset_tokens"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    token_hash: Mapped[str] = mapped_column(String(128), unique=True, nullable=False, index=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    consumed: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False, index=True)


# 36. In-App Notifications (Account-based Guardian Circle alerts, check-ins, SOS)
class InAppNotification(Base, UUIDPrimaryKeyMixin, TimestampMixin):
    __tablename__ = "in_app_notifications"
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    category: Mapped[str] = mapped_column(String(40), default="safety", nullable=False, index=True)
    # sos_alert | guardian_invite | check_in | journey | system
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    body: Mapped[str] = mapped_column(Text, nullable=False)
    delivery_status: Mapped[str] = mapped_column(String(24), default="delivered", nullable=False)
    # pending | delivered | failed | retry_scheduled
    is_read: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False, index=True)
    related_id: Mapped[str | None] = mapped_column(String(64))
    is_demo: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)


# 33. Evidence Vault File Metadata Extension via existing table is handled cleanly by column additions in migration
# (We add file_name, content_type, size_bytes, notes to EvidenceRecord below via Edit)
