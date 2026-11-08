from typing import Annotated

from fastapi import APIRouter, Depends, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import get_current_user, rate_limit
from app.core.errors import AppError
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_password,
    verify_password,
)
from app.db.session import get_session
from app.models import MusicianProfile, User
from app.schemas.auth import LoginRequest, RefreshRequest, SignupRequest, TokenPair, UserOut

router = APIRouter(prefix="/auth", tags=["auth"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


def _token_pair(user: User) -> TokenPair:
    return TokenPair(
        access_token=create_access_token(user.id),
        refresh_token=create_refresh_token(user.id),
    )


@router.post(
    "/signup",
    response_model=UserOut,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(rate_limit())],
)
async def signup(payload: SignupRequest, db: DbSession) -> UserOut:
    email = payload.email.lower().strip()
    existing = (await db.execute(select(User.id).where(User.email == email))).scalar_one_or_none()
    if existing is not None:
        raise AppError("email_taken", "That email is already registered.", 409)

    user = User(
        role=payload.role,
        name=payload.name.strip(),
        email=email,
        password_hash=hash_password(payload.password),
        location=payload.location.strip(),
    )
    db.add(user)
    await db.flush()
    if payload.role == "musician":
        db.add(MusicianProfile(user_id=user.id))
    await db.commit()
    await db.refresh(user)
    return UserOut.model_validate(user)


@router.post("/login", response_model=TokenPair, dependencies=[Depends(rate_limit())])
async def login(payload: LoginRequest, db: DbSession) -> TokenPair:
    user = (
        await db.execute(select(User).where(User.email == payload.email.lower().strip()))
    ).scalar_one_or_none()
    if user is None or not verify_password(payload.password, user.password_hash):
        raise AppError("invalid_credentials", "Invalid email or password.", 401)
    return _token_pair(user)


@router.post("/refresh", response_model=TokenPair, dependencies=[Depends(rate_limit())])
async def refresh(payload: RefreshRequest, db: DbSession) -> TokenPair:
    user_id = decode_token(payload.refresh_token, "refresh")
    user = await db.get(User, user_id)
    if user is None:
        raise AppError("invalid_token", "Account no longer exists.", 401)
    return _token_pair(user)


@router.get("/me", response_model=UserOut)
async def me(user: User = Depends(get_current_user)) -> UserOut:
    return UserOut.model_validate(user)
