"""Phase 4 production notification queue table

Revision ID: 0004_phase4_production
Revises: 0003_phase3_advanced_ecosystem
Create Date: 2026-12-28
"""
from __future__ import annotations

from alembic import op
import sqlalchemy as sa

revision = "0004_phase4_production"
down_revision = "0003_phase3_advanced_ecosystem"
branch_labels = None
depends_on = None


def upgrade() -> None:
    bind = op.get_bind()
    insp = sa.inspect(bind)
    if "notification_queue" not in insp.get_table_names():
        op.create_table(
            "notification_queue",
            sa.Column("id", sa.String(36), primary_key=True),
            sa.Column("user_id", sa.String(36), sa.ForeignKey("users.id", ondelete="SET NULL"), nullable=True),
            sa.Column("event_ref", sa.String(80), nullable=False),
            sa.Column("recipient_label", sa.String(160), nullable=False),
            sa.Column("phone", sa.String(32), nullable=True),
            sa.Column("email", sa.String(255), nullable=True),
            sa.Column("channel", sa.String(32), nullable=False, server_default="sms"),
            sa.Column("message_summary", sa.Text(), nullable=False),
            sa.Column("is_simulated_event", sa.Boolean(), nullable=False, server_default=sa.true()),
            sa.Column("status", sa.String(24), nullable=False, server_default="pending"),
            sa.Column("attempts", sa.Integer(), nullable=False, server_default="0"),
            sa.Column("max_attempts", sa.Integer(), nullable=False, server_default="3"),
            sa.Column("last_error", sa.Text(), nullable=True),
            sa.Column("next_retry_at", sa.DateTime(timezone=True), nullable=True),
            sa.Column("sent_at", sa.DateTime(timezone=True), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        )
        op.create_index("ix_notification_queue_user_id", "notification_queue", ["user_id"])
        op.create_index("ix_notification_queue_event_ref", "notification_queue", ["event_ref"])
        op.create_index("ix_notification_queue_status", "notification_queue", ["status"])


def downgrade() -> None:
    op.drop_table("notification_queue")
