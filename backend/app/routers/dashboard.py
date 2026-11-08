from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.db.session import get_session
from app.models import Application, Gig, Invite, Review, User
from app.schemas.dashboard import DashboardOut
from app.core.deps import get_current_user

router = APIRouter(tags=["dashboard"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


@router.get("/dashboard", response_model=DashboardOut)
async def get_dashboard(
    db: DbSession,
    current_user: User = Depends(get_current_user),
) -> DashboardOut:
    uid = current_user.id
    role = current_user.role

    if role == "musician":
        counts = (
            await db.execute(
                select(Application.status, func.count(Application.id))
                .where(Application.musician_id == uid)
                .group_by(Application.status)
            )
        ).all()
        status_counts = {s: int(c) for s, c in counts}
        upcoming = (
            await db.execute(
                select(func.count(Gig.id))
                .join(Application, Application.gig_id == Gig.id)
                .where(Application.musician_id == uid, Application.status == "accepted", Gig.status == "booked")
            )
        ).scalar_one()
        invites_waiting = (
            await db.execute(
                select(func.count(Invite.id)).where(Invite.musician_id == uid, Invite.status == "sent")
            )
        ).scalar_one()
        avg_row = (
            await db.execute(
                select(func.avg(Review.rating), func.count(Review.id)).where(Review.to_user_id == uid)
            )
        ).one()
        avg = float(avg_row[0]) if avg_row[0] is not None else None

        recent_apps = (
            await db.execute(
                select(Application.id, Application.status, Gig.title)
                .join(Gig, Gig.id == Application.gig_id)
                .where(Application.musician_id == uid)
                .order_by(Application.created_at.desc())
                .limit(5)
            )
        ).all()
        recent_invites = (
            await db.execute(
                select(Invite.id, Invite.status, User.name)
                .join(User, User.id == Invite.recruiter_id)
                .where(Invite.musician_id == uid)
                .order_by(Invite.created_at.desc())
                .limit(5)
            )
        ).all()
        recent = [
            {"type": "application", "id": str(aid), "status": s, "title": t} for aid, s, t in recent_apps
        ] + [
            {"type": "invite", "id": str(iid), "status": s, "from": n} for iid, s, n in recent_invites
        ]
        return DashboardOut(
            role=role,
            user_id=uid,
            applications_pending=status_counts.get("pending", 0),
            applications_accepted=status_counts.get("accepted", 0),
            applications_rejected=status_counts.get("rejected", 0),
            applications_withdrawn=status_counts.get("withdrawn", 0),
            upcoming_booked_gigs=int(upcoming),
            invites_waiting=int(invites_waiting),
            average_rating=avg,
            review_count=int(avg_row[1] or 0),
            recent_activity=recent,
        )

    if role == "client":
        gig_counts = (
            await db.execute(
                select(Gig.status, func.count(Gig.id))
                .where(Gig.client_id == uid)
                .group_by(Gig.status)
            )
        ).all()
        status_counts = {s: int(c) for s, c in gig_counts}
        awaiting = (
            await db.execute(
                select(func.count(Application.id))
                .join(Gig, Gig.id == Application.gig_id)
                .where(Gig.client_id == uid, Application.status == "pending")
            )
        ).scalar_one()
        recent_gigs = (
            await db.execute(
                select(Gig.id, Gig.title, Gig.status)
                .where(Gig.client_id == uid)
                .order_by(Gig.created_at.desc())
                .limit(5)
            )
        ).all()
        recent = [
            {"type": "gig", "id": str(gid), "status": s, "title": t} for gid, t, s in recent_gigs
        ]
        return DashboardOut(
            role=role,
            user_id=uid,
            gigs_open=status_counts.get("open", 0),
            gigs_booked=status_counts.get("booked", 0),
            gigs_completed=status_counts.get("completed", 0),
            gigs_cancelled=status_counts.get("cancelled", 0),
            gigs_total=sum(status_counts.values()),
            applicants_awaiting_decision=int(awaiting),
            recent_activity=recent,
        )

    if role == "recruiter":
        # Recruiters can also post gigs as clients per Phase 2, so include gig counts too
        invite_counts = (
            await db.execute(
                select(Invite.status, func.count(Invite.id))
                .where(Invite.recruiter_id == uid)
                .group_by(Invite.status)
            )
        ).all()
        status_counts = {s: int(c) for s, c in invite_counts}
        gig_counts = (
            await db.execute(
                select(Gig.status, func.count(Gig.id))
                .where(Gig.client_id == uid)
                .group_by(Gig.status)
            )
        ).all()
        gig_status = {s: int(c) for s, c in gig_counts}
        recent_invites = (
            await db.execute(
                select(Invite.id, Invite.status, User.name)
                .join(User, User.id == Invite.musician_id)
                .where(Invite.recruiter_id == uid)
                .order_by(Invite.created_at.desc())
                .limit(5)
            )
        ).all()
        recent = [
            {"type": "invite", "id": str(iid), "status": s, "to": n} for iid, s, n in recent_invites
        ]
        return DashboardOut(
            role=role,
            user_id=uid,
            invites_sent=sum(status_counts.values()),
            invites_accepted=status_counts.get("accepted", 0),
            invites_declined=status_counts.get("declined", 0),
            invites_pending=status_counts.get("sent", 0),
            gigs_open=gig_status.get("open", 0),
            gigs_booked=gig_status.get("booked", 0),
            gigs_completed=gig_status.get("completed", 0),
            gigs_cancelled=gig_status.get("cancelled", 0),
            gigs_total=sum(gig_status.values()),
            recent_activity=recent,
        )

    return DashboardOut(role=role, user_id=uid, recent_activity=[])
