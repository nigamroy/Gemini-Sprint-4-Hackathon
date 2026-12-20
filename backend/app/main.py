"""PhysioMirror FastAPI application entrypoint.

Enforces 100% Zero-Video Privacy via pure ASGI middleware on `/api/v1/*`,
auto-initializes SQLite (or Neon Lakebase Postgres via `DATABASE_URL`) and
seeds the Week 4 Post-ACL demo patient `pat_ramesh_01` on startup.
"""

from __future__ import annotations

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
import json
import os
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from starlette.types import ASGIApp, Message, Receive, Scope, Send

from app.config import (
    GEMINI_MODEL_ID,
    MAX_TELEMETRY_PAYLOAD_BYTES,
    get_settings,
)
from app.db import get_db_manager
from app.routes import (
    assistant,
    patients,
    prescriptions,
    protocols,
    reports,
    sessions,
    tts,
)
from app.schemas import HealthResponse

_FORBIDDEN_MEDIA_PREFIXES = (
    "image/",
    "video/",
    "multipart/form-data",
)


class ZeroVideoPrivacyMiddleware:
    """Pure ASGI middleware enforcing PhysioMirror's 100% Zero-Video Privacy Policy.

    On all `/api/v1/*` routes:
    1. Rejects `Content-Type` starting with `image/`, `video/`, or `multipart/form-data`
       with HTTP 415 and `{"error": "ZERO_VIDEO_POLICY", ...}`.
    2. Rejects any request payload exceeding 32,768 bytes (checked via both
       `Content-Length` header and actual streamed body length) with HTTP 413
       and `{"error": "PAYLOAD_TOO_LARGE", ...}`.
    """

    def __init__(self, app: ASGIApp, max_bytes: int = MAX_TELEMETRY_PAYLOAD_BYTES) -> None:
        self.app = app
        self.max_bytes = max_bytes

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        path: str = scope.get("path", "")
        if not path.startswith("/api/v1/"):
            await self.app(scope, receive, send)
            return

        headers = {
            k.decode("latin-1").lower(): v.decode("latin-1")
            for k, v in scope.get("headers", [])
        }

        # 1. Block raw media uploads immediately (HTTP 415)
        raw_content_type = headers.get("content-type", "").split(";", 1)[0].strip().lower()
        if any(raw_content_type.startswith(prefix) for prefix in _FORBIDDEN_MEDIA_PREFIXES):
            await self._send_json_error(
                send,
                status_code=415,
                payload={
                    "error": "ZERO_VIDEO_POLICY",
                    "detail": "Raw media uploads are strictly prohibited by PhysioMirror privacy policy.",
                },
            )
            return

        # 2. Check declared Content-Length (HTTP 413)
        raw_content_length = headers.get("content-length")
        if raw_content_length is not None:
            try:
                declared_length = int(raw_content_length)
            except ValueError:
                declared_length = 0
            if declared_length > self.max_bytes:
                await self._send_json_error(
                    send,
                    status_code=413,
                    payload={
                        "error": "PAYLOAD_TOO_LARGE",
                        "detail": "Telemetry payloads must remain under 32 KB.",
                    },
                )
                return

        # 3. Buffer and measure actual streamed body length for methods with body
        method = scope.get("method", "GET").upper()
        if method in {"POST", "PUT", "PATCH"}:
            chunks: list[bytes] = []
            total_bytes = 0
            while True:
                message = await receive()
                if message["type"] == "http.disconnect":
                    return
                body_part = message.get("body", b"")
                if body_part:
                    total_bytes += len(body_part)
                    if total_bytes > self.max_bytes:
                        await self._send_json_error(
                            send,
                            status_code=413,
                            payload={
                                "error": "PAYLOAD_TOO_LARGE",
                                "detail": "Telemetry payloads must remain under 32 KB.",
                            },
                        )
                        return
                    chunks.append(body_part)
                if not message.get("more_body", False):
                    break

            buffered_body = b"".join(chunks)
            body_sent = False

            async def replay_receive() -> Message:
                nonlocal body_sent
                if not body_sent:
                    body_sent = True
                    return {
                        "type": "http.request",
                        "body": buffered_body,
                        "more_body": False,
                    }
                return {"type": "http.disconnect"}

            await self.app(scope, replay_receive, send)
            return

        await self.app(scope, receive, send)

    @staticmethod
    async def _send_json_error(send: Send, status_code: int, payload: dict[str, str]) -> None:
        body = json.dumps(payload).encode("utf-8")
        await send(
            {
                "type": "http.response.start",
                "status": status_code,
                "headers": [
                    (b"content-type", b"application/json"),
                    (b"content-length", str(len(body)).encode("ascii")),
                    (b"x-physiomirror-zero-video", b"enforced"),
                ],
            }
        )
        await send(
            {
                "type": "http.response.body",
                "body": body,
                "more_body": False,
            }
        )


@asynccontextmanager
async def lifespan(_app: FastAPI) -> AsyncIterator[None]:
    """Initialize database tables and seed demo clinician data on startup."""
    manager = get_db_manager()
    await manager.init_and_seed()
    yield
    await manager.dispose()


def create_app() -> FastAPI:
    """Create and configure the PhysioMirror FastAPI application."""
    settings = get_settings()

    application = FastAPI(
        title="PhysioMirror Clinical Telemetry API",
        version="1.0.0",
        description=(
            "Offline-first home physiotherapy backend with strict Zero-Video Privacy "
            "enforcement, structured telemetry storage, clinician Safe ROM Ceiling "
            "prescriptions, <=12 KB SVG WhatsApp Doctor Cards, and non-diagnostic "
            "multilingual assistance."
        ),
        lifespan=lifespan,
    )

    # Zero-Video Privacy middleware wraps routes; CORS wraps outermost so 413/415 carry CORS headers.
    application.add_middleware(
        ZeroVideoPrivacyMiddleware,
        max_bytes=MAX_TELEMETRY_PAYLOAD_BYTES,
    )
    application.add_middleware(
        CORSMiddleware,
        allow_origins=settings.parsed_cors_origins(),
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    application.include_router(protocols.router)
    application.include_router(sessions.router)
    application.include_router(patients.router)
    application.include_router(prescriptions.router)
    application.include_router(reports.router)
    application.include_router(assistant.router)
    application.include_router(tts.router)

    @application.get("/health", response_model=HealthResponse, tags=["system"])
    async def health_check() -> HealthResponse:
        manager = get_db_manager()
        current_settings = get_settings()
        return HealthResponse(
            status="ok",
            service="physiomirror-backend",
            db_mode=manager.db_mode,
            zero_video_policy_active=True,
            max_payload_bytes=MAX_TELEMETRY_PAYLOAD_BYTES,
            gemini_configured=bool((current_settings.gemini_api_key or "").strip()),
            gemini_model=GEMINI_MODEL_ID,
        )

    # Optional unified web hosting (Google Cloud Run single-service deployment):
    # When STATIC_WEB_DIR points to a built Flutter Web directory containing index.html,
    # mount it at `/` AFTER all `/api/v1/*` and `/health` routes so one HTTPS URL serves
    # both the frontend and backend with zero CORS issues.
    static_web_env = (os.getenv("STATIC_WEB_DIR") or "").strip()
    if static_web_env:
        static_web_path = Path(static_web_env)
        if static_web_path.is_dir() and (static_web_path / "index.html").is_file():
            application.mount(
                "/",
                StaticFiles(directory=str(static_web_path), html=True),
                name="flutter_web",
            )

    return application


app = create_app()
