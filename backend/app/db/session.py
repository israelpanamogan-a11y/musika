"""Async SQLAlchemy engine and session factory."""
from collections.abc import AsyncIterator

from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.core.config import settings

# pool_pre_ping  -> transparently replaces connections the server dropped
# pool_recycle   -> proactively recycles before a serverless Postgres (Neon,
#                   Supabase) closes an idle connection out from under us
# small pool     -> a free-tier serverless Postgres has limited backends
engine = create_async_engine(
    settings.database_url,
    pool_pre_ping=True,
    pool_recycle=300,
    pool_size=5,
    max_overflow=5,
    pool_timeout=30,
)
SessionMaker = async_sessionmaker(bind=engine, class_=AsyncSession, expire_on_commit=False)


async def get_session() -> AsyncIterator[AsyncSession]:
    async with SessionMaker() as session:
        try:
            yield session
        except Exception:
            await session.rollback()
            raise
