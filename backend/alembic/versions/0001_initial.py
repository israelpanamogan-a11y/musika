"""initial schema: users, musician_profiles, gigs, applications, invites, reviews

Revision ID: 0001
Revises:
Create Date: 2026-10-27

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None

_ENUMS = {
    "user_role": "('musician', 'client', 'recruiter')",
    "gig_status": "('open', 'booked', 'completed', 'cancelled')",
    "application_status": "('pending', 'accepted', 'rejected', 'withdrawn')",
    "invite_status": "('sent', 'accepted', 'declined')",
}


def _create_enum(name: str, values: str) -> None:
    op.execute(
        f"DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = '{name}') "
        f"THEN CREATE TYPE {name} AS ENUM {values}; END IF; END $$;"
    )


def _drop_enum(name: str) -> None:
    op.execute(
        f"DO $$ BEGIN IF EXISTS (SELECT 1 FROM pg_type WHERE typname = '{name}') "
        f"THEN DROP TYPE {name}; END IF; END $$;"
    )


def _stamp() -> list[sa.Column]:
    return [
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    ]


def upgrade() -> None:
    for enum_name, enum_values in _ENUMS.items():
        _create_enum(enum_name, enum_values)
    op.execute("CREATE EXTENSION IF NOT EXISTS pg_trgm")

    op.create_table(
        "users",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("gen_random_uuid()")),
        sa.Column("role", postgresql.ENUM(name="user_role", create_type=False), nullable=False,
                  server_default=sa.text("'musician'")),
        sa.Column("name", sa.String(length=120), nullable=False),
        sa.Column("email", sa.String(length=255), nullable=False),
        sa.Column("password_hash", sa.String(length=255), nullable=False),
        sa.Column("location", sa.String(length=120), nullable=False, server_default=""),
        *_stamp(),
    )
    op.create_index("ix_users_email", "users", ["email"], unique=True)
    op.create_index("ix_users_name_trgm", "users", [sa.text("name gin_trgm_ops")],
                    postgresql_using="gin")

    op.create_table(
        "musician_profiles",
        sa.Column("user_id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("genres", postgresql.ARRAY(sa.String(length=40)), nullable=False,
                  server_default=sa.text("'{}'::varchar[]")),
        sa.Column("bio", sa.Text(), nullable=False, server_default=""),
        sa.Column("rate_min", sa.Numeric(10, 2), nullable=False, server_default=sa.text("0")),
        sa.Column("available", sa.Boolean(), nullable=False, server_default=sa.text("true")),
        sa.Column("demo_link", sa.String(length=400), nullable=True),
        *_stamp(),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"],
                                name="fk_musician_profiles_user_id_users", ondelete="CASCADE"),
    )
    op.create_index("ix_musician_profiles_genres", "musician_profiles", ["genres"],
                    postgresql_using="gin")
    op.create_index("ix_musician_profiles_bio_trgm", "musician_profiles",
                    [sa.text("bio gin_trgm_ops")], postgresql_using="gin")

    op.create_table(
        "gigs",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("gen_random_uuid()")),
        sa.Column("client_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("title", sa.String(length=150), nullable=False),
        sa.Column("genre_needed", sa.String(length=80), nullable=False, server_default=""),
        sa.Column("location", sa.String(length=120), nullable=False, server_default=""),
        sa.Column("date", sa.Date(), nullable=True),
        sa.Column("budget", sa.Numeric(10, 2), nullable=False, server_default=sa.text("0")),
        sa.Column("description", sa.Text(), nullable=False, server_default=""),
        sa.Column("status", postgresql.ENUM(name="gig_status", create_type=False), nullable=False,
                  server_default=sa.text("'open'")),
        *_stamp(),
        sa.ForeignKeyConstraint(["client_id"], ["users.id"],
                                name="fk_gigs_client_id_users", ondelete="CASCADE"),
    )
    op.create_index("ix_gigs_status_date", "gigs", ["status", "date"])
    op.create_index("ix_gigs_location", "gigs", ["location"])
    op.create_index("ix_gigs_title_trgm", "gigs", [sa.text("title gin_trgm_ops")],
                    postgresql_using="gin")

    op.create_table(
        "applications",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("gen_random_uuid()")),
        sa.Column("gig_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("musician_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("message", sa.Text(), nullable=False, server_default=""),
        sa.Column("demo_link", sa.String(length=400), nullable=True),
        sa.Column("status", postgresql.ENUM(name="application_status", create_type=False),
                  nullable=False, server_default=sa.text("'pending'")),
        *_stamp(),
        sa.ForeignKeyConstraint(["gig_id"], ["gigs.id"],
                                name="fk_applications_gig_id_gigs", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["musician_id"], ["users.id"],
                                name="fk_applications_musician_id_users", ondelete="CASCADE"),
        sa.UniqueConstraint("gig_id", "musician_id", name="uq_applications_gig_id_musician_id"),
    )
    op.create_index("ix_applications_gig_id", "applications", ["gig_id"])
    op.create_index("ix_applications_musician_id", "applications", ["musician_id"])

    op.create_table(
        "invites",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("gen_random_uuid()")),
        sa.Column("recruiter_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("musician_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("message", sa.Text(), nullable=False, server_default=""),
        sa.Column("status", postgresql.ENUM(name="invite_status", create_type=False), nullable=False,
                  server_default=sa.text("'sent'")),
        *_stamp(),
        sa.ForeignKeyConstraint(["recruiter_id"], ["users.id"],
                                name="fk_invites_recruiter_id_users", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["musician_id"], ["users.id"],
                                name="fk_invites_musician_id_users", ondelete="CASCADE"),
    )
    op.create_index("ix_invites_musician_id", "invites", ["musician_id"])
    op.create_index("uq_invites_pending", "invites", ["recruiter_id", "musician_id"], unique=True,
                    postgresql_where=sa.text("status = 'sent'"))

    op.create_table(
        "reviews",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("gen_random_uuid()")),
        sa.Column("to_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("from_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("gig_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("rating", sa.Integer(), nullable=False),
        sa.Column("comment", sa.Text(), nullable=False, server_default=""),
        *_stamp(),
        sa.ForeignKeyConstraint(["to_user_id"], ["users.id"],
                                name="fk_reviews_to_user_id_users", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["from_user_id"], ["users.id"],
                                name="fk_reviews_from_user_id_users", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["gig_id"], ["gigs.id"],
                                name="fk_reviews_gig_id_gigs", ondelete="CASCADE"),
        sa.UniqueConstraint("from_user_id", "to_user_id", "gig_id",
                            name="uq_reviews_from_user_id_to_user_id_gig_id"),
        sa.CheckConstraint("rating BETWEEN 1 AND 5", name="ck_reviews_rating_range"),
    )


def downgrade() -> None:
    op.drop_table("reviews")
    op.drop_table("invites")
    op.drop_table("applications")
    op.drop_table("gigs")
    op.drop_table("musician_profiles")
    op.drop_table("users")
    # pg_trgm is intentionally left installed.
    for enum_name in reversed(list(_ENUMS.keys())):
        _drop_enum(enum_name)
