"""Phase 3 AI intelligence and advanced safety ecosystem tables & columns

Revision ID: 0003_phase3_advanced_ecosystem
Revises: 0002_phase2_core_backend
Create Date: 2026-12-28
"""
from __future__ import annotations

from alembic import op
import sqlalchemy as sa

revision = "0003_phase3_advanced_ecosystem"
down_revision = "0002_phase2_core_backend"
branch_labels = None
depends_on = None


def _table_exists(insp, name: str) -> bool:
    return name in insp.get_table_names()


def _column_exists(insp, table: str, col: str) -> bool:
    return any(c["name"] == col for c in insp.get_columns(table))


def upgrade() -> None:
    bind = op.get_bind()
    insp = sa.inspect(bind)
    is_pg = bind.dialect.name == "postgresql"

    # 1. Extend evidence_records for real private uploads
    if _table_exists(insp, "evidence_records"):
        for col_name, col in [
            ("original_filename", sa.Column("original_filename", sa.String(255), nullable=False, server_default="evidence.bin")),
            ("content_type", sa.Column("content_type", sa.String(120), nullable=False, server_default="application/octet-stream")),
            ("size_bytes", sa.Column("size_bytes", sa.Integer(), nullable=False, server_default="0")),
            ("notes", sa.Column("notes", sa.Text(), nullable=True)),
        ]:
            if not _column_exists(insp, "evidence_records", col_name):
                op.add_column("evidence_records", col)

    # 2. New table: safety_digital_twins
    if not _table_exists(insp, "safety_digital_twins"):
        op.create_table(
            "safety_digital_twins",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False),
            sa.Column("consent_granted", sa.Boolean(), nullable=False, server_default=sa.false()),
            sa.Column("commute_mode", sa.String(32), nullable=False, server_default="walking"),
            sa.Column("typical_travel_window", sa.String(48), nullable=False, server_default="evening"),
            sa.Column("travel_solo_frequency", sa.String(32), nullable=False, server_default="often"),
            sa.Column("emergency_readiness_level", sa.String(32), nullable=False, server_default="moderate"),
            sa.Column("home_safe_zone_label", sa.String(160), nullable=True),
            sa.Column("preferred_safe_havens", sa.JSON(), nullable=False),
            sa.Column("opted_in_factors", sa.JSON(), nullable=False),
            sa.Column("notes", sa.Text(), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        )
        op.create_index("ix_safety_digital_twins_user_id", "safety_digital_twins", ["user_id"])

    # 3. New table: circle_invites
    if not _table_exists(insp, "circle_invites"):
        op.create_table(
            "circle_invites",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("circle_id", sa.String(36), sa.ForeignKey("safety_circles.id", ondelete="CASCADE"), nullable=False),
            sa.Column("invited_by_user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("invitee_email", sa.String(255), nullable=False),
            sa.Column("invite_code", sa.String(32), unique=True, nullable=False),
            sa.Column("status", sa.String(24), nullable=False, server_default="pending"),
            sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        )
        op.create_index("ix_circle_invites_circle_id", "circle_invites", ["circle_id"])
        op.create_index("ix_circle_invites_invite_code", "circle_invites", ["invite_code"])
        op.create_index("ix_circle_invites_invitee_email", "circle_invites", ["invitee_email"])

    # 4. New table: guardian_requests
    if not _table_exists(insp, "guardian_requests"):
        op.create_table(
            "guardian_requests",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("requester_user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("assigned_guardian_id", sa.String(36), sa.ForeignKey("guardians.id", ondelete="SET NULL"), nullable=True),
            sa.Column("corridor", sa.String(200), nullable=False),
            sa.Column("request_type", sa.String(64), nullable=False, server_default="Escort Request"),
            sa.Column("urgency", sa.String(16), nullable=False, server_default="MEDIUM"),
            sa.Column("summary", sa.Text(), nullable=False),
            sa.Column("latitude", sa.Float(), nullable=True),
            sa.Column("longitude", sa.Float(), nullable=True),
            sa.Column("status", sa.String(24), nullable=False, server_default="open"),
            sa.Column("notes", sa.Text(), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        )
        op.create_index("ix_guardian_requests_requester", "guardian_requests", ["requester_user_id"])
        op.create_index("ix_guardian_requests_status", "guardian_requests", ["status"])
        op.create_index("ix_guardian_requests_coords", "guardian_requests", ["latitude", "longitude"])

    if is_pg:
        op.execute("ALTER TABLE guardian_requests ADD COLUMN IF NOT EXISTS geom geography(POINT, 4326);")
        op.execute("CREATE INDEX IF NOT EXISTS ix_guardian_requests_geom ON guardian_requests USING GIST (geom);")


def downgrade() -> None:
    bind = op.get_bind()
    if bind.dialect.name == "postgresql":
        op.execute("DROP INDEX IF EXISTS ix_guardian_requests_geom;")
        op.execute("ALTER TABLE guardian_requests DROP COLUMN IF EXISTS geom;")
    op.drop_table("guardian_requests")
    op.drop_table("circle_invites")
    op.drop_table("safety_digital_twins")
