import datetime as dt
import uuid

from pydantic import BaseModel, ConfigDict, Field


class ReviewCreate(BaseModel):
    rating: int = Field(ge=1, le=5)
    comment: str = Field(default="", max_length=5000)


class ReviewOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    to_user_id: uuid.UUID
    to_user_name: str | None = None
    from_user_id: uuid.UUID
    from_user_name: str | None = None
    gig_id: uuid.UUID
    rating: int
    comment: str
    created_at: dt.datetime
