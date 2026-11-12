"""profile photos

Revision ID: 0003
Revises: 0002
Create Date: 2026-11-12

Adds:
- users.photo_url (server-relative path of the profile photo, NULL = none)
"""
from alembic import op
import sqlalchemy as sa

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "users",
        sa.Column("photo_url", sa.String(length=400), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("users", "photo_url")
