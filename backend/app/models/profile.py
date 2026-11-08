import datetime as dt
import decimal
import uuid

from sqlalchemy import ARRAY, Boolean, DateTime, ForeignKey, Index, Numeric, String, Text, func, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class MusicianProfile(Base):
    __tablename__ = "musician_profiles"

    __table_args__ = (
        Index("ix_musician_profiles_bio_trgm", text("bio gin_trgm_ops"), postgresql_using="gin"),
        Index("ix_musician_profiles_genres", "genres", postgresql_using="gin"),
    )

    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_musician_profiles_user_id_users"),
        primary_key=True,
    )
    genres: Mapped[list[str]] = mapped_column(
        ARRAY(String(40)), nullable=False, default=list, server_default=text("'{}'::varchar[]")
    )
    bio: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    rate_min: Mapped[decimal.Decimal] = mapped_column(
        Numeric(10, 2), nullable=False, default=decimal.Decimal("0"), server_default=text("0")
    )
    available: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=True, server_default=text("true")
    )
    demo_link: Mapped[str | None] = mapped_column(String(400), nullable=True)
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )
