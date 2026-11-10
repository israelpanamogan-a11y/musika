"""Password hashing (bcrypt) and JWT access/refresh token creation.

Phase 6: refresh tokens carry the user's `token_version`. Bumping that counter
invalidates every previously issued refresh token (logout-everywhere, password
reset), without needing a server-side token blacklist.
"""
import time
import uuid

import bcrypt
import jwt

from app.core.config import settings
from app.core.errors import AppError

_ACCESS_TTL_SECONDS = settings.access_token_minutes * 60
_REFRESH_TTL_SECONDS = settings.refresh_token_days * 24 * 60 * 60


def hash_password(password: str) -> str:
    return bcrypt.hashpw(password.encode("utf-8"), bcrypt.gensalt(rounds=12)).decode("utf-8")


def verify_password(password: str, password_hash: str) -> bool:
    try:
        return bcrypt.checkpw(password.encode("utf-8"), password_hash.encode("utf-8"))
    except ValueError:
        return False


def _create_token(user_id: uuid.UUID, token_type: str, ttl_seconds: int,
                  token_version: int = 0) -> str:
    now = int(time.time())
    payload: dict[str, object] = {
        "sub": str(user_id),
        "type": token_type,
        "iat": now,
        "exp": now + ttl_seconds,
    }
    if token_type == "refresh":
        payload["ver"] = token_version
    return jwt.encode(payload, settings.secret_key, algorithm="HS256")


def create_access_token(user_id: uuid.UUID) -> str:
    return _create_token(user_id, "access", _ACCESS_TTL_SECONDS)


def create_refresh_token(user_id: uuid.UUID, token_version: int = 0) -> str:
    return _create_token(user_id, "refresh", _REFRESH_TTL_SECONDS, token_version)


def decode_token(token: str, expected_type: str) -> uuid.UUID:
    """Decode a JWT and return the subject UUID. Raises AppError(401) on failure."""
    try:
        payload = jwt.decode(token, settings.secret_key, algorithms=["HS256"])
    except jwt.ExpiredSignatureError as exc:
        raise AppError("invalid_token", "Token has expired.", 401) from exc
    except jwt.InvalidTokenError as exc:
        raise AppError("invalid_token", "Token is invalid.", 401) from exc

    if payload.get("type") != expected_type:
        raise AppError("invalid_token", f"Expected a {expected_type} token.", 401)

    try:
        return uuid.UUID(str(payload["sub"]))
    except (KeyError, ValueError) as exc:
        raise AppError("invalid_token", "Token subject is invalid.", 401) from exc


def decode_refresh_token(token: str) -> tuple[uuid.UUID, int]:
    """Decode a refresh token -> (user_id, token_version). Raises AppError(401)."""
    try:
        payload = jwt.decode(token, settings.secret_key, algorithms=["HS256"])
    except jwt.ExpiredSignatureError as exc:
        raise AppError("invalid_token", "Token has expired.", 401) from exc
    except jwt.InvalidTokenError as exc:
        raise AppError("invalid_token", "Token is invalid.", 401) from exc

    if payload.get("type") != "refresh":
        raise AppError("invalid_token", "Expected a refresh token.", 401)

    try:
        user_id = uuid.UUID(str(payload["sub"]))
    except (KeyError, ValueError) as exc:
        raise AppError("invalid_token", "Token subject is invalid.", 401) from exc

    try:
        version = int(payload.get("ver", 0))
    except (TypeError, ValueError):
        version = 0
    return user_id, version
