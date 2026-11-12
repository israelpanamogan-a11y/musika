from typing import Annotated

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy import func, or_, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import require_roles, write_rate_limit
from app.core.errors import AppError
from app.db.session import get_session
from app.models import Application, Gig, User
from app.schemas.gigs import GigCreate, GigDetailOut, GigOut, GigPage, GigUpdate

router = APIRouter(tags=["gigs"])
DbSession = Annotated[AsyncSession, Depends(get_session)]

_GIG_STATUSES = {"open", "booked", "completed", "cancelled"}


async def _gig_out(db: AsyncSession, gig: Gig) -> GigOut:
    client = await db.get(User, gig.client_id)
    return GigOut(
        id=gig.id,
        client_id=gig.client_id,
        client_name=client.name if client else None,
        client_photo_url=client.photo_url if client else None,
        title=gig.title,
        genre_needed=gig.genre_needed,
        location=gig.location,
        date=gig.date,
        budget=gig.budget,
        description=gig.description,
        status=gig.status,
        created_at=gig.created_at,
        updated_at=gig.updated_at,
    )


@router.get("/gigs", response_model=GigPage)
async def list_gigs(
    db: DbSession,
    q: str | None = None,
    genre: str | None = None,
    location: str | None = None,
    min_budget: float | None = Query(default=None, ge=0),
    gig_status: str | None = Query(default=None, alias="status"),
    sort: str = Query(default="date", pattern="^(date|budget|newest)$"),
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
) -> GigPage:
    stmt = select(Gig)
    if q:
        pattern = f"%{q.strip()}%"
        stmt = stmt.where(
            or_(Gig.title.ilike(pattern), Gig.description.ilike(pattern), Gig.genre_needed.ilike(pattern))
        )
    if genre:
        stmt = stmt.where(Gig.genre_needed.ilike(f"%{genre.strip()}%"))
    if location:
        stmt = stmt.where(Gig.location.ilike(f"%{location.strip()}%"))
    if min_budget is not None:
        stmt = stmt.where(Gig.budget >= min_budget)
    if gig_status:
        if gig_status not in _GIG_STATUSES:
            raise AppError("validation_error", "Invalid gig status.", 422)
        stmt = stmt.where(Gig.status == gig_status)

    total = (await db.execute(select(func.count()).select_from(stmt.subquery()))).scalar_one()

    if sort == "budget":
        stmt = stmt.order_by(Gig.budget.desc())
    elif sort == "newest":
        stmt = stmt.order_by(Gig.created_at.desc())
    else:  # date: nulls last, then newest first
        stmt = stmt.order_by(Gig.date.asc().nulls_last(), Gig.created_at.desc())

    stmt = stmt.limit(limit).offset(offset)
    gigs = (await db.execute(stmt)).scalars().all()

    items = [await _gig_out(db, g) for g in gigs]
    return GigPage(items=items, total=int(total), limit=limit, offset=offset)


@router.get("/gigs/{gig_id}", response_model=GigDetailOut)
async def get_gig(gig_id: str, db: DbSession) -> GigDetailOut:
    import uuid

    try:
        gid = uuid.UUID(str(gig_id))
    except ValueError as exc:
        raise AppError("not_found", "Gig not found.", 404) from exc
    gig = await db.get(Gig, gid)
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    base = await _gig_out(db, gig)
    count = (await db.execute(select(func.count(Application.id)).where(Application.gig_id == gid))).scalar_one()
    return GigDetailOut(**base.model_dump(), applicant_count=int(count))


@router.post(
    "/gigs",
    response_model=GigOut,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(write_rate_limit(times=10, window_seconds=3600))],
)
async def create_gig(
    payload: GigCreate,
    db: DbSession,
    current_user: User = Depends(require_roles("client", "recruiter")),
) -> GigOut:
    gig = Gig(
        client_id=current_user.id,
        title=payload.title.strip(),
        genre_needed=payload.genre_needed.strip(),
        location=payload.location.strip(),
        date=payload.date,
        budget=payload.budget,
        description=payload.description.strip(),
        status="open",
    )
    db.add(gig)
    await db.commit()
    await db.refresh(gig)
    return await _gig_out(db, gig)


@router.put("/gigs/{gig_id}", response_model=GigOut)
async def update_gig(
    gig_id: str,
    payload: GigUpdate,
    db: DbSession,
    current_user: User = Depends(require_roles("client", "recruiter")),
) -> GigOut:
    import uuid

    try:
        gid = uuid.UUID(str(gig_id))
    except ValueError as exc:
        raise AppError("not_found", "Gig not found.", 404) from exc
    gig = await db.get(Gig, gid)
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    if gig.client_id != current_user.id:
        raise AppError("forbidden", "You can only edit your own gigs.", 403)
    if gig.status != "open":
        raise AppError("conflict", "Only open gigs can be edited.", 409)
    data = payload.model_dump(exclude_unset=True)
    if "title" in data and data["title"] is not None:
        gig.title = data["title"].strip()
    if "genre_needed" in data and data["genre_needed"] is not None:
        gig.genre_needed = data["genre_needed"].strip()
    if "location" in data and data["location"] is not None:
        gig.location = data["location"].strip()
    if "date" in data:
        gig.date = data["date"]
    if "budget" in data and data["budget"] is not None:
        gig.budget = data["budget"]
    if "description" in data and data["description"] is not None:
        gig.description = data["description"].strip()
    await db.commit()
    await db.refresh(gig)
    return await _gig_out(db, gig)


@router.post("/gigs/{gig_id}/cancel", response_model=GigOut)
async def cancel_gig(
    gig_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("client", "recruiter")),
) -> GigOut:
    import uuid

    try:
        gid = uuid.UUID(str(gig_id))
    except ValueError as exc:
        raise AppError("not_found", "Gig not found.", 404) from exc
    gig = await db.get(Gig, gid)
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    if gig.client_id != current_user.id:
        raise AppError("forbidden", "You can only cancel your own gigs.", 403)
    if gig.status == "cancelled":
        raise AppError("conflict", "Gig is already cancelled.", 409)
    if gig.status == "completed":
        raise AppError("conflict", "Completed gigs cannot be cancelled.", 409)
    gig.status = "cancelled"
    await db.execute(
        update(Application)
        .where(Application.gig_id == gid, Application.status == "pending")
        .values(status="rejected")
    )
    await db.commit()
    await db.refresh(gig)
    return await _gig_out(db, gig)


@router.post("/gigs/{gig_id}/complete", response_model=GigOut)
async def complete_gig(
    gig_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("client", "recruiter")),
) -> GigOut:
    import uuid

    try:
        gid = uuid.UUID(str(gig_id))
    except ValueError as exc:
        raise AppError("not_found", "Gig not found.", 404) from exc
    gig = await db.get(Gig, gid)
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    if gig.client_id != current_user.id:
        raise AppError("forbidden", "You can only complete your own gigs.", 403)
    if gig.status != "booked":
        raise AppError("conflict", "Only booked gigs can be marked completed.", 409)
    gig.status = "completed"
    await db.commit()
    await db.refresh(gig)
    return await _gig_out(db, gig)
