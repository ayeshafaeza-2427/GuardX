"""Final intelligence ecosystem: in-app notifications table

Revision ID: 0006_final_intelligence_eco
Revises: 0005_emergency_safety_upgrades
Create Date: 2026-12-30
"""
from __future__ import annotations

from alembic import op
import sqlalchemy as sa

revision = "0006_final_intelligence_eco"
down_revision = "0005_emergency_safety_upgrades"
branch_labels = None
depends_on = None


def upgrade() -> None:
    bind = op.get_bind()
    insp = sa.inspect(bind)
    if "in_app_notifications" not in insp.get_table_names():
        op.create_table(
            "in_app_notifications",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("category", sa.String(40), nullable=False, server_default="safety"),
            sa.Column("title", sa.String(160), nullable=False),
            sa.Column("body", sa.Text(), nullable=False),
            sa.Column("delivery_status", sa.String(24), nullable=False, server_default="delivered"),
            sa.Column("is_read", sa.Boolean(), nullable=False, server_default=sa.text("false")),
            sa.Column("related_id", sa.String(64), nullable=True),
            sa.Column("is_demo", sa.Boolean(), nullable=False, server_default=sa.text("false")),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        )
        op.create_index("ix_in_app_notifications_user_id", "in_app_notifications", ["user_id"])
        op.create_index("ix_in_app_notifications_is_read", "in_app_notifications", ["is_read"])


def downgrade() -> None:
    op.drop_table("in_app_notifications")
