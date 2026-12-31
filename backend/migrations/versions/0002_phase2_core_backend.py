"""Phase 2 core backend tables, columns, and conditional PostgreSQL/PostGIS spatial support

Revision ID: 0002_phase2_core_backend
Revises: 0001_initial_schema
Create Date: 2026-12-28
"""
from __future__ import annotations

from alembic import op
import sqlalchemy as sa

revision = "0002_phase2_core_backend"
down_revision = "0001_initial_schema"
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

    # 1. New table: user_sessions
    if not _table_exists(insp, "user_sessions"):
        op.create_table(
            "user_sessions",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("access_jti", sa.String(64), unique=True, nullable=False),
            sa.Column("refresh_token_hash", sa.String(128), unique=True, nullable=False),
            sa.Column("user_agent", sa.String(255), nullable=True),
            sa.Column("ip_address", sa.String(64), nullable=True),
            sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("revoked", sa.Boolean(), nullable=False, server_default=sa.false()),
            sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        )
        op.create_index("ix_user_sessions_user_id", "user_sessions", ["user_id"])
        op.create_index("ix_user_sessions_access_jti", "user_sessions", ["access_jti"])
        op.create_index("ix_user_sessions_refresh_token_hash", "user_sessions", ["refresh_token_hash"])
        op.create_index("ix_user_sessions_revoked", "user_sessions", ["revoked"])

    # 2. Extend emergency_events & make latitude/longitude nullable (for SOS without GPS permission)
    if _table_exists(insp, "emergency_events"):
        for col_name, col in [
            ("location_permission_granted", sa.Column("location_permission_granted", sa.Boolean(), nullable=False, server_default=sa.false())),
            ("accuracy_meters", sa.Column("accuracy_meters", sa.Float(), nullable=True)),
            ("trigger_notes", sa.Column("trigger_notes", sa.Text(), nullable=True)),
            ("cancelled_at", sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True)),
        ]:
            if not _column_exists(insp, "emergency_events", col_name):
                op.add_column("emergency_events", col)
        with op.batch_alter_table("emergency_events") as batch_op:
            batch_op.alter_column("latitude", existing_type=sa.Float(), nullable=True)
            batch_op.alter_column("longitude", existing_type=sa.Float(), nullable=True)

    # 3. Extend emergency_notifications
    if _table_exists(insp, "emergency_notifications"):
        for col_name, col in [
            ("contact_id", sa.Column("contact_id", sa.String(36), nullable=True)),
            ("recipient_target", sa.Column("recipient_target", sa.String(255), nullable=True)),
            ("provider_name", sa.Column("provider_name", sa.String(48), nullable=False, server_default="simulated")),
            ("provider_message", sa.Column("provider_message", sa.Text(), nullable=True)),
            ("sent_at", sa.Column("sent_at", sa.DateTime(timezone=True), nullable=True)),
        ]:
            if not _column_exists(insp, "emergency_notifications", col_name):
                op.add_column("emergency_notifications", col)

    # 4. Extend location_sharing_permissions
    if _table_exists(insp, "location_sharing_permissions"):
        for col_name, col in [
            ("sos_event_id", sa.Column("sos_event_id", sa.String(36), nullable=True)),
            ("permission_granted", sa.Column("permission_granted", sa.Boolean(), nullable=False, server_default=sa.true())),
            ("last_latitude", sa.Column("last_latitude", sa.Float(), nullable=True)),
            ("last_longitude", sa.Column("last_longitude", sa.Float(), nullable=True)),
            ("last_accuracy_meters", sa.Column("last_accuracy_meters", sa.Float(), nullable=True)),
            ("last_location_at", sa.Column("last_location_at", sa.DateTime(timezone=True), nullable=True)),
            ("revoked_at", sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True)),
        ]:
            if not _column_exists(insp, "location_sharing_permissions", col_name):
                op.add_column("location_sharing_permissions", col)

    # 5. New table: location_updates
    if not _table_exists(insp, "location_updates"):
        op.create_table(
            "location_updates",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column(
                "share_id",
                sa.String(36),
                sa.ForeignKey("location_sharing_permissions.id", ondelete="CASCADE"),
                nullable=True,
            ),
            sa.Column(
                "sos_event_id",
                sa.String(36),
                sa.ForeignKey("emergency_events.id", ondelete="SET NULL"),
                nullable=True,
            ),
            sa.Column("latitude", sa.Float(), nullable=False),
            sa.Column("longitude", sa.Float(), nullable=False),
            sa.Column("accuracy_meters", sa.Float(), nullable=True),
            sa.Column("heading", sa.Float(), nullable=True),
            sa.Column("speed_mps", sa.Float(), nullable=True),
            sa.Column("battery_percent", sa.Integer(), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        )
        op.create_index("ix_location_updates_user_id", "location_updates", ["user_id"])
        op.create_index("ix_location_updates_share_id", "location_updates", ["share_id"])
        op.create_index("ix_location_updates_sos_event_id", "location_updates", ["sos_event_id"])
        op.create_index("ix_location_updates_coords", "location_updates", ["latitude", "longitude"])

    # 6. Extend community_incidents & add incident_verifications
    if _table_exists(insp, "community_incidents"):
        if not _column_exists(insp, "community_incidents", "reporter_label"):
            op.add_column(
                "community_incidents",
                sa.Column("reporter_label", sa.String(120), nullable=False, server_default="Verified Member"),
            )

    if not _table_exists(insp, "incident_verifications"):
        op.create_table(
            "incident_verifications",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column(
                "incident_id",
                sa.String(36),
                sa.ForeignKey("community_incidents.id", ondelete="CASCADE"),
                nullable=False,
            ),
            sa.Column("user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
            sa.UniqueConstraint("incident_id", "user_id", name="uq_incident_verification"),
        )
        op.create_index("ix_incident_verifications_incident_id", "incident_verifications", ["incident_id"])
        op.create_index("ix_incident_verifications_user_id", "incident_verifications", ["user_id"])

    # 7. Conditional PostGIS spatial columns & GiST indexes on PostgreSQL
    if is_pg:
        op.execute("CREATE EXTENSION IF NOT EXISTS postgis;")
        for table in ("emergency_events", "community_incidents", "safety_resources", "location_updates"):
            op.execute(f"ALTER TABLE {table} ADD COLUMN IF NOT EXISTS geom geography(POINT, 4326);")
            op.execute(f"CREATE INDEX IF NOT EXISTS ix_{table}_geom ON {table} USING GIST (geom);")


def downgrade() -> None:
    bind = op.get_bind()
    is_pg = bind.dialect.name == "postgresql"
    if is_pg:
        for table in ("location_updates", "safety_resources", "community_incidents", "emergency_events"):
            op.execute(f"DROP INDEX IF EXISTS ix_{table}_geom;")
            op.execute(f"ALTER TABLE {table} DROP COLUMN IF EXISTS geom;")
    op.drop_table("incident_verifications")
    op.drop_table("location_updates")
    op.drop_table("user_sessions")
