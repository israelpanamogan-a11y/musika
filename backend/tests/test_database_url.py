"""The database_url normaliser must handle real managed-provider URLs.

Neon/Supabase/Railway hand out libpq-style URLs. asyncpg rejects `sslmode`
and `channel_binding`, so the app would crash on boot in production without
this translation.
"""
import pytest

from app.core.config import Settings


@pytest.mark.parametrize(
    ("raw", "expected"),
    [
        (
            "postgresql://u:p@ep-cool-name.aws.neon.tech/neondb?sslmode=require",
            "postgresql+asyncpg://u:p@ep-cool-name.aws.neon.tech/neondb?ssl=require",
        ),
        (
            "postgresql://u:p@ep-x.neon.tech/neondb?sslmode=require&channel_binding=require",
            "postgresql+asyncpg://u:p@ep-x.neon.tech/neondb?ssl=require",
        ),
        (
            "postgres://u:p@db.example.com:5432/musika?sslmode=verify-full",
            "postgresql+asyncpg://u:p@db.example.com:5432/musika?ssl=verify-full",
        ),
        (
            "postgresql://postgres.pw:abc@aws-0-ap-southeast-1.pooler.supabase.com:6543/postgres?sslmode=require",
            "postgresql+asyncpg://postgres.pw:abc@aws-0-ap-southeast-1.pooler.supabase.com:6543/postgres?ssl=require",
        ),
        (
            "postgresql://postgres:pass@railway-host:5432/railway?sslmode=require",
            "postgresql+asyncpg://postgres:pass@railway-host:5432/railway?ssl=require",
        ),
        (
            "postgresql+asyncpg://postgres:postgres@localhost:5432/musika_api",
            "postgresql+asyncpg://postgres:postgres@localhost:5432/musika_api",
        ),
        (
            "postgresql://postgres:postgres@localhost:5432/musika_api",
            "postgresql+asyncpg://postgres:postgres@localhost:5432/musika_api",
        ),
        (
            "postgres://u:p@host:5432/db",
            "postgresql+asyncpg://u:p@host:5432/db",
        ),
    ],
)
def test_database_url_is_normalised_for_asyncpg(raw, expected):
    assert Settings(database_url=raw).database_url == expected


def test_neon_url_has_no_libpq_only_params():
    """asyncpg would raise TypeError on sslmode / channel_binding."""
    url = Settings(
        database_url=(
            "postgresql://u:p@ep-x.neon.tech/neondb"
            "?sslmode=require&channel_binding=require&application_name=musika"
        )
    ).database_url
    assert "sslmode" not in url
    assert "channel_binding" not in url
    assert "ssl=require" in url
    # Other params are preserved.
    assert "application_name=musika" in url
