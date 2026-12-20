# PhysioMirror — Self-Contained Multi-Stage Google Cloud Run Production Image
# Builds both the Flutter Web release bundle and the FastAPI Clinical Telemetry
# & Neural TTS backend into one compact container served over Google-managed HTTPS.
#
# Works directly with:
#   1. Google Cloud Shell: `gcloud run deploy physiomirror --source . --region asia-south1 --allow-unauthenticated --memory 1Gi`
#   2. Google Cloud Run -> Continuously deploy from GitHub (3 clicks, zero CLI)
#
# Zero-Video Privacy: MediaPipe Pose Landmarker Full runs 100% in the user's
# browser RAM. FastAPI middleware blocks media uploads (415) and >32 KB payloads (413).

# ---------------------------------------------------------------------------
# Stage 1: Compile Flutter Web release bundle
# ---------------------------------------------------------------------------
FROM ghcr.io/cirruslabs/flutter:stable AS flutter-builder

WORKDIR /src/app

COPY app/pubspec.yaml ./
RUN flutter config --enable-web && flutter pub get

COPY app/lib ./lib
COPY app/web ./web
COPY app/assets ./assets
COPY app/analysis_options.yaml ./

RUN flutter build web --release --dart-define=API_BASE_URL=

# ---------------------------------------------------------------------------
# Stage 2: Minimal Python FastAPI + Static Flutter Web Runtime
# ---------------------------------------------------------------------------
FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080 \
    STATIC_WEB_DIR=/app/static_web \
    DATABASE_URL=sqlite+aiosqlite:////tmp/physiomirror.db \
    PATH="/app/.venv/bin:$PATH"

WORKDIR /app

COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

COPY backend/pyproject.toml backend/uv.lock ./
RUN uv sync --frozen --no-dev --no-install-project

COPY backend/app ./app
COPY --from=flutter-builder /src/app/build/web ./static_web

EXPOSE 8080

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8080}"]
