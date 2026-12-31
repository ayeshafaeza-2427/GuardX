"""Emergency safety upgrades: OTP challenges, password resets, journey metadata

Revision ID: 0005_emergency_safety_upgrades
Revises: 0004_phase4_production
Create Date: 2026-12-30
"""
from __future__ import annotations

from alembic import op
import sqlalchemy as sa

revision = "0005_emergency_safety_upgrades"
down_revision = "0004_phase4_production"
branch_labels = None
depends_on = None


def upgrade() -> None:
    bind = op.get_bind()
    insp = sa.inspect(bind)
    tables = set(insp.get_table_names())

    if "otp_challenges" not in tables:
        op.create_table(
            "otp_challenges",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=True),
            sa.Column("phone", sa.String(32), nullable=False),
            sa.Column("purpose", sa.String(24), nullable=False, server_default="login"),
            sa.Column("code_hash", sa.String(128), nullable=False),
            sa.Column("attempts", sa.Integer(), nullable=False, server_default="0"),
            sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("consumed", sa.Boolean(), nullable=False, server_default=sa.text("false")),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        )
        op.create_index("ix_otp_challenges_phone", "otp_challenges", ["phone"])
        op.create_index("ix_otp_challenges_consumed", "otp_challenges", ["consumed"])

    if "password_reset_tokens" not in tables:
        op.create_table(
            "password_reset_tokens",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("token_hash", sa.String(128), nullable=False, unique=True),
            sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("consumed", sa.Boolean(), nullable=False, server_default=sa.text("false")),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        )
        op.create_index("ix_password_reset_tokens_user_id", "password_reset_tokens", ["user_id"])

    if "journeys" in tables:
        existing_cols = {c["name"] for c in insp.get_columns("journeys")}
        new_cols = [
            ("origin_label", sa.Column("origin_label", sa.String(200), nullable=True)),
            ("destination_label", sa.Column("destination_label", sa.String(200), nullable=True)),
            ("destination_lat", sa.Column("destination_lat", sa.Float(), nullable=True)),
            ("destination_lng", sa.Column("destination_lng", sa.Float(), nullable=True)),
            ("expected_arrival_at", sa.Column("expected_arrival_at", sa.DateTime(timezone=True), nullable=True)),
            ("share_with_contacts", sa.Column("share_with_contacts", sa.Boolean(), nullable=False, server_default=sa.text("false"))),
            ("last_battery_percent", sa.Column("last_battery_percent", sa.Integer(), nullable=True)),
        ]
        for col_name, col_def in new_cols:
            if col_name not in existing_cols:
                op.add_column("journeys", col_def)


def downgrade() -> None:
    op.drop_table("password_reset_tokens")
    op.drop_table("otp_challenges")
