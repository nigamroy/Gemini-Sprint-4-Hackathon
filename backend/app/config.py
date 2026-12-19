"""Environment configuration for the PhysioMirror FastAPI backend.

Supports optional Neon (Lakebase Postgres) via `DATABASE_URL` with clean asyncpg
SSL query handling, and automatically falls back to local SQLite (`aiosqlite`)
when `DATABASE_URL` is unset so offline-first demos work out of the box.
"""

from __future__ import annotations

from functools import lru_cache
from typing import Any
from urllib.parse import parse_qsl, urlencode, urlsplit, urlunsplit

from pydantic_settings import BaseSettings, SettingsConfigDict

DEFAULT_SQLITE_URL = "sqlite+aiosqlite:///./physiomirror.db"
GEMINI_MODEL_ID = "gemini-helium"
MAX_TELEMETRY_PAYLOAD_BYTES = 32_768  # 32 KB strict Zero-Video middleware ceiling
MAX_DOCTOR_CARD_SVG_BYTES = 12_288  # 12 KB strict WhatsApp Doctor Card ceiling


class Settings(BaseSettings):
    """Application settings loaded from environment variables or `.env`."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    database_url: str | None = None
    gemini_api_key: str | None = None
    cors_origins: str = "*"

    def normalized_database_config(self) -> tuple[str, dict[str, Any], str]:
        """Return `(sqlalchemy_async_url, connect_args, db_mode)`.

        Converts Neon/Postgres `postgresql://` or `postgres://` URLs into
        `postgresql+asyncpg://` and extracts SSL parameters (`sslmode`,
        `channel_binding`) into asyncpg-compatible `connect_args`.
        """
        raw = (self.database_url or "").strip()
        if not raw:
            return DEFAULT_SQLITE_URL, {}, "local-sqlite"

        if raw.startswith("sqlite"):
            if raw.startswith("sqlite:///"):
                return raw.replace("sqlite:///", "sqlite+aiosqlite:///", 1), {}, "local-sqlite"
            if raw.startswith("sqlite://"):
                return raw.replace("sqlite://", "sqlite+aiosqlite://", 1), {}, "local-sqlite"
            return raw, {}, "local-sqlite"

        if raw.startswith(("postgres://", "postgresql://", "postgresql+asyncpg://")):
            parsed = urlsplit(raw)
            query_pairs = parse_qsl(parsed.query, keep_blank_values=True)
            filtered_pairs: list[tuple[str, str]] = []
            connect_args: dict[str, Any] = {}

            for key, value in query_pairs:
                lower_key = key.lower()
                if lower_key == "sslmode":
                    lower_val = value.lower()
                    if lower_val in {"require", "verify-ca", "verify-full", "prefer"}:
                        connect_args["ssl"] = "require"
                    elif lower_val == "disable":
                        connect_args["ssl"] = False
                elif lower_key == "channel_binding":
                    # asyncpg does not accept channel_binding as a URL kwarg
                    continue
                elif lower_key == "ssl":
                    connect_args["ssl"] = value
                else:
                    filtered_pairs.append((key, value))

            rebuilt = urlunsplit(
                (
                    "postgresql+asyncpg",
                    parsed.netloc,
                    parsed.path,
                    urlencode(filtered_pairs),
                    parsed.fragment,
                )
            )
            return rebuilt, connect_args, "neon-postgres"

        return raw, {}, "custom"

    def parsed_cors_origins(self) -> list[str]:
        raw = (self.cors_origins or "*").strip()
        if raw == "*" or not raw:
            return ["*"]
        return [origin.strip() for origin in raw.split(",") if origin.strip()]


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Return cached application settings."""
    return Settings()
