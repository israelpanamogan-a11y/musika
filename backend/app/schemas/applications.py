import datetime as dt
import uuid

from pydantic import BaseModel, ConfigDict, Field


class ApplicationCreate(BaseModel):
    message: str = Field(default="", max_length=5000)
    demo_link: str | None = Field(default=None, max_length=400)


class ApplicationOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    gig_id: uuid.UUID
    musician_id: uuid.UUID
    musician_name: str | None = None
    gig_title: str | None = None
    gig_status: str | None = None
    message: str
    demo_link: str | None
    status: str
    created_at: dt.datetime
    updated_at: dt.datetime


class ApplicationPage(BaseModel):
    items: list[ApplicationOut]
    total: int
    limit: int
    offset: int
