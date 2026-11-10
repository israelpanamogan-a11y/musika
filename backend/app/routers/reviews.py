from typing import Annotated

from fastapi import APIRouter, Depends, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.core.deps import get_current_user, write_rate_limit
from app.db.session import get_session
from app.models import Application, Gig, Review, User
from app.schemas.reviews import ReviewCreate, ReviewOut

router = APIRouter(tags=["reviews"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


@router.post(
    "/gigs/{gig_id}/reviews",
    response_model=ReviewOut,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(write_rate_limit(times=10, window_seconds=3600))],
)
async def create_review(
    gig_id: str,
    payload: ReviewCreate,
    db: DbSession,
    current_user: User = Depends(get_current_user),
) -> ReviewOut:
    import uuid

    try:
        gid = uuid.UUID(str(gig_id))
    except ValueError as exc:
        raise AppError("not_found", "Gig not found.", 404) from exc
    gig = await db.get(Gig, gid)
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    if gig.status != "completed":
        raise AppError("conflict", "Reviews can only be left for completed gigs.", 409)

    # Find the booked musician for this gig
    booked = (
        await db.execute(
            select(Application.musician_id).where(
                Application.gig_id == gid, Application.status == "accepted"
            )
        )
    ).scalar_one_or_none()

    to_user_id: object | None = None
    if current_user.id == gig.client_id:
        # gig owner reviews the booked musician
        if booked is None:
            raise AppError("conflict", "No booked musician found for this gig.", 409)
        to_user_id = booked
    elif booked is not None and current_user.id == booked:
        # booked musician reviews the gig owner
        to_user_id = gig.client_id
    else:
        raise AppError("forbidden", "Only the gig owner and booked musician can review.", 403)

    if to_user_id == current_user.id:
        raise AppError("validation_error", "You cannot review yourself.", 422)

    existing = (
        await db.execute(
            select(Review.id).where(
                Review.from_user_id == current_user.id, Review.gig_id == gid
            )
        )
    ).scalar_one_or_none()
    if existing is not None:
        raise AppError("conflict", "You already reviewed this gig.", 409)

    review = Review(
        to_user_id=to_user_id,  # type: ignore[arg-type]
        from_user_id=current_user.id,
        gig_id=gid,
        rating=payload.rating,
        comment=payload.comment.strip(),
    )
    db.add(review)
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise AppError("conflict", "You already reviewed this gig.", 409) from exc
    await db.refresh(review)

    from_user = await db.get(User, review.from_user_id)
    to_user = await db.get(User, review.to_user_id)
    return ReviewOut(
        id=review.id,
        to_user_id=review.to_user_id,
        to_user_name=to_user.name if to_user else None,
        from_user_id=review.from_user_id,
        from_user_name=from_user.name if from_user else None,
        gig_id=review.gig_id,
        rating=review.rating,
        comment=review.comment,
        created_at=review.created_at,
    )
