import datetime as dt
import decimal
import uuid

from pydantic import BaseModel, ConfigDict, Field


class GigCreate(BaseModel):
    title: str = Field(min_length=1, max_length=150)
    genre_needed: str = Field(default="", max_length=80)
    location: str = Field(default="", max_length=120)
    date: dt.date | None = None
    budget: decimal.Decimal = Field(default=decimal.Decimal("0"), ge=0)
    description: str = Field(default="", max_length=10000)


class GigUpdate(BaseModel):
    title: str | None = Field(default=None, min_length=1, max_length=150)
    genre_needed: str | None = Field(default=None, max_length=80)
    location: str | None = Field(default=None, max_length=120)
    date: dt.date | None = None
    budget: decimal.Decimal | None = Field(default=None, ge=0)
    description: str | None = Field(default=None, max_length=10000)


class GigOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    client_id: uuid.UUID
    client_name: str | None = None
    client_photo_url: str | None = None
    title: str
    genre_needed: str
    location: str
    date: dt.date | None
    budget: decimal.Decimal
    description: str
    status: str
    created_at: dt.datetime
    updated_at: dt.datetime


class GigDetailOut(GigOut):
    applicant_count: int = 0

    #: Whether the signed-in user may leave a review for this gig. Only the
    #: venue that posted it and the musician they booked can.
    can_review: bool = False

    #: Whether the signed-in user has already reviewed this gig.
    has_reviewed: bool = False


class GigPage(BaseModel):
    items: list[GigOut]
    total: int
    limit: int
    offset: int
