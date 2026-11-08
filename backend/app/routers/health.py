from fastapi import APIRouter, Depends
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.db.session import get_session

router = APIRouter(prefix="/health", tags=["ops"])


@router.get("")
async def health(db: AsyncSession = Depends(get_session)) -> dict[str, str]:
    try:
        await db.execute(text("SELECT 1"))
    except Exception as exc:  # pragma: no cover - only when DB is unreachable
        raise AppError("db_unreachable", "Database is unreachable.", 503) from exc
    return {"status": "ok", "database": "connected"}
