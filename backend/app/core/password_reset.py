"""Password reset + session revocation service (Phase 6)."""
import datetime as dt
import hashlib
import secrets

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.email import get_email_sender
from app.core.security import hash_password
from app.models import PasswordResetToken, User

_RESET_TOKEN_BYTES = 32


def _hash_token(raw_token: str) -> str:
    return hashlib.sha256(raw_token.encode("utf-8")).hexdigest()


async def create_reset_token(db: AsyncSession, user: User) -> str:
    """Create a single-use reset token, invalidate older ones, email the link.

    Returns the raw token (only ever stored hashed).
    """
    raw = secrets.token_urlsafe(_RESET_TOKEN_BYTES)
    now = dt.datetime.now(dt.timezone.utc)
    await db.execute(
        update(PasswordResetToken)
        .where(
            PasswordResetToken.user_id == user.id,
            PasswordResetToken.used_at.is_(None),
        )
        .values(used_at=now)
    )
    db.add(
        PasswordResetToken(
            user_id=user.id,
            token_hash=_hash_token(raw),
            expires_at=now + dt.timedelta(minutes=settings.password_reset_minutes),
        )
    )
    await db.commit()

    link = f"{settings.public_web_url.rstrip('/')}/reset-password?token={raw}"
    sender = get_email_sender()
    sender.send(
        to=user.email,
        subject="Reset your Musika password",
        body=(
            f"Hi {user.name},\n\n"
            f"Use the link below to set a new password. "
            f"It expires in {settings.password_reset_minutes} minutes and can be used once.\n\n"
            f"{link}\n\n"
            "If you didn't ask for this, you can ignore this email - "
            "your password stays unchanged.\n\n"
            "- Musika"
        ),
    )
    return raw


async def reset_password(db: AsyncSession, raw_token: str, new_password: str) -> User:
    """Consume a reset token and set a new password. Invalidates all sessions."""
    token_hash = _hash_token(raw_token)
    row = (
        await db.execute(select(PasswordResetToken).where(PasswordResetToken.token_hash == token_hash))
    ).scalar_one_or_none()
    if row is None:
        raise _invalid_token()
    if not row.is_usable():
        raise _invalid_token()

    user = await db.get(User, row.user_id)
    if user is None:
        raise _invalid_token()

    user.password_hash = hash_password(new_password)
    user.token_version += 1  # revoke every previously issued refresh token
    row.used_at = dt.datetime.now(dt.timezone.utc)
    await db.commit()
    await db.refresh(user)
    return user


async def revoke_all_sessions(db: AsyncSession, user: User) -> None:
    """Invalidate all refresh tokens for a user (logout-everywhere)."""
    user.token_version += 1
    await db.commit()


def _invalid_token():
    from app.core.errors import AppError

    return AppError("invalid_token", "This reset link is invalid or has expired.", 400)
