import uuid

from pydantic import BaseModel


class DashboardOut(BaseModel):
    role: str

    # musician
    applications_pending: int | None = None
    applications_accepted: int | None = None
    applications_rejected: int | None = None
    applications_withdrawn: int | None = None
    upcoming_booked_gigs: int | None = None
    invites_waiting: int | None = None
    average_rating: float | None = None
    review_count: int | None = None

    # client
    gigs_open: int | None = None
    gigs_booked: int | None = None
    gigs_completed: int | None = None
    gigs_cancelled: int | None = None
    gigs_total: int | None = None
    applicants_awaiting_decision: int | None = None

    # recruiter
    invites_sent: int | None = None
    invites_accepted: int | None = None
    invites_declined: int | None = None
    invites_pending: int | None = None

    # shared recent activity (ids as strings for frontend convenience)
    recent_activity: list[dict] = []

    # keep user id for convenience
    user_id: uuid.UUID | None = None
