"""Profile photo endpoints.

Every role (musician, client, recruiter) can upload one photo for their own
profile.  The route is always about *the signed-in user* — there is no user id
in the path — so one account can never touch another account's photo.
"""
from typing import Annotated

from fastapi import APIRouter, Depends, File, UploadFile
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import get_current_user, write_rate_limit
from app.core.errors import AppError
from app.core.uploads import (
    delete_photo,
    detect_image_type,
    read_limited,
    store_photo,
)
from app.db.session import get_session
from app.models import User
from app.schemas.photos import PhotoOut

router = APIRouter(tags=["profile"])
DbSession = Annotated[AsyncSession, Depends(get_session)]

# Content types a client may claim. The real check is the magic bytes, but
# rejecting an obviously wrong claim early gives a clearer error message.
_ALLOWED_DECLARED = {"image/jpeg", "image/png", "image/webp"}
# Browsers often send this when they cannot work out a file's type (a file
# picked from disk has no reliable type), so it is not a red flag by itself.
_NEUTRAL_DECLARED = {"", "application/octet-stream", "binary/octet-stream", "application/binary"}


@router.post("/profile/photo", response_model=PhotoOut)
async def upload_profile_photo(
    db: DbSession,
    current_user: User = Depends(get_current_user),
    file: UploadFile = File(...),
    _: None = Depends(write_rate_limit()),
) -> PhotoOut:
    """Upload (or replace) the signed-in user's profile photo."""
    declared = (file.content_type or "").split(";")[0].strip().lower()
    if declared not in _ALLOWED_DECLARED and declared not in _NEUTRAL_DECLARED:
        raise AppError(
            "unsupported_media_type",
            "Only JPEG, PNG or WebP images are allowed.",
            415,
        )

    data = await read_limited(file)
    if not data:
        raise AppError("empty_file", "The uploaded file is empty.", 400)

    mime = detect_image_type(data)
    if mime is None:
        # The bytes are not an image, whatever the client said they were.
        raise AppError(
            "unsupported_media_type",
            "That file is not a valid JPEG, PNG or WebP image.",
            415,
        )

    # Replace, not accumulate: store the new photo first, and only drop the
    # old one once the new one is safely on disk. If storing fails, the
    # account keeps the photo it had.
    previous = current_user.photo_url
    photo_url = store_photo(str(current_user.id), data, mime)
    delete_photo(previous)
    current_user.photo_url = photo_url
    await db.commit()
    await db.refresh(current_user)
    return PhotoOut(photo_url=photo_url)


@router.delete("/profile/photo", response_model=PhotoOut)
async def delete_profile_photo(
    db: DbSession,
    current_user: User = Depends(get_current_user),
    _: None = Depends(write_rate_limit()),
) -> PhotoOut:
    """Remove the signed-in user's profile photo."""
    delete_photo(current_user.photo_url)
    current_user.photo_url = None
    await db.commit()
    await db.refresh(current_user)
    return PhotoOut(photo_url=None)
