import datetime as dt
import uuid

from sqlalchemy import DateTime, ForeignKey, Index, String, Text, UniqueConstraint, func, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.db.enums import APPLICATION_STATUS


class Application(Base):
    __tablename__ = "applications"

    __table_args__ = (
        UniqueConstraint("gig_id", "musician_id", name="uq_applications_gig_id_musician_id"),
        Index("ix_applications_gig_id", "gig_id"),
        Index("ix_applications_musician_id", "musician_id"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    gig_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("gigs.id", ondelete="CASCADE", name="fk_applications_gig_id_gigs"),
        nullable=False,
    )
    musician_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_applications_musician_id_users"),
        nullable=False,
    )
    message: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    demo_link: Mapped[str | None] = mapped_column(String(400), nullable=True)
    status: Mapped[str] = mapped_column(APPLICATION_STATUS, nullable=False, default="pending")
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )
