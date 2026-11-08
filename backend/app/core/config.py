"""Application settings loaded from environment / backend/.env."""
from functools import lru_cache

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    database_url: str = "postgresql+asyncpg://postgres:postgres@localhost:5432/musika_api"
    secret_key: str = "musika-dev-secret-2026"
    access_token_minutes: int = 30
    refresh_token_days: int = 14
    cors_origins: list[str] = ["*"]
    auth_rate_limit: int = 30
    auth_rate_window: int = 60

    @field_validator("database_url", mode="before")
    @classmethod
    def _force_async_driver(cls, value: str) -> str:
        url = str(value)
        if url.startswith("postgres://"):
            url = url.replace("postgres://", "postgresql+asyncpg://", 1)
        elif url.startswith("postgresql://"):
            url = url.replace("postgresql://", "postgresql+asyncpg://", 1)
        return url


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
