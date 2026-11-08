import datetime as dt
import uuid

from pydantic import BaseModel, ConfigDict, Field


class InviteCreate(BaseModel):
    musician_id: uuid.UUID
    message: str = Field(default="", max_length=5000)


class InviteOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    recruiter_id: uuid.UUID
    recruiter_name: str | None = None
    musician_id: uuid.UUID
    musician_name: str | None = None
    message: str
    status: str
    created_at: dt.datetime
    updated_at: dt.datetime


class InvitePage(BaseModel):
    items: list[InviteOut]
    total: int
    limit: int
    offset: int
