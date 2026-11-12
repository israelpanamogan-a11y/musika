import datetime as dt
import decimal
import uuid

from pydantic import BaseModel, ConfigDict, Field


class MusicianOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    email: str
    location: str
    photo_url: str | None = None
    genres: list[str]
    bio: str
    rate_min: decimal.Decimal
    available: bool
    demo_link: str | None
    average_rating: float | None = None
    review_count: int = 0
    created_at: dt.datetime


class ReviewOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    from_user_id: uuid.UUID
    from_user_name: str | None = None
    to_user_id: uuid.UUID
    gig_id: uuid.UUID
    rating: int
    comment: str
    created_at: dt.datetime


class MusicianDetailOut(MusicianOut):
    reviews: list[ReviewOut] = []


class MusicianPage(BaseModel):
    items: list[MusicianOut]
    total: int
    limit: int
    offset: int


class ProfileUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    location: str | None = Field(default=None, max_length=120)
    genres: list[str] | None = Field(default=None, max_length=20)
    bio: str | None = Field(default=None, max_length=5000)
    rate_min: decimal.Decimal | None = Field(default=None, ge=0)
    available: bool | None = None
    demo_link: str | None = Field(default=None, max_length=400)
