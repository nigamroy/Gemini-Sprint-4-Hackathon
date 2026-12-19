---
description: Locked technology stack, free-tier API policy, workspace directory structure, and parallel multi-agent ownership boundaries.
---

# Rule 04: Architecture, Free-Tier Stack & Multi-Agent Ownership

## 1. Locked Technology Stack (100% Free-Tier Development)

| Layer | Technology | Cost / Free-Tier Guarantee | Notes |
| :--- | :--- | :--- | :--- |
| **Frontend App** | **Flutter** (Dart 3, Material 3 customized) | 100% Free & Open Source | Targets **Web (Chrome live demo)** + **Android / iOS** from one codebase |
| **State & Routing** | `flutter_riverpod` + `go_router` | Free | Clean, testable, predictable state; zero global mutable singletons |
| **On-Device Pose AI** | **MediaPipe Pose Landmarker (33 3D joints)** | 100% Free, On-Device, Offline | Web: `@mediapipe/tasks-vision` (WebGL/WASM) bridged via `dart:js_interop`. Mobile: `google_mlkit_pose_detection` (33 3D landmarks) + `camera` |
| **IMU Tilt Sensor** | `sensors_plus` + native `TYPE_ROTATION_VECTOR` | 100% Free, On-Device | Web Desktop Demo includes explicit `Simulated IMU Tilt (0°–20°)` calibration slider running the identical 3D rotation matrix |
| **Voice & Depth Audio** | `flutter_tts` + PCM/WebAudio depth tone | 100% Free, Offline | 5 languages: `en-IN`, `hi-IN`, `ta-IN`, `te-IN`, `kn-IN`; `<120 ms` cue latency |
| **Voice Abort** | `speech_to_text` + large tactile STOP button | 100% Free | Detects `"Stop"` / `"रुको"` and halts session immediately |
| **Doctor Card Share** | Flutter `RepaintBoundary` PNG + SVG + `wa.me` / `share_plus` | 100% Free | Generates crisp lightweight WhatsApp Doctor Card (metrics only) |
| **Backend API** | **FastAPI** (Python 3.12+, `uv`, Pydantic v2) | 100% Free & Open Source | Zero-video middleware, structured telemetry sync, clinician portal APIs |
| **Database** | **Neon (Lakebase Postgres)** via `DATABASE_URL` | Free Tier (0.5 GB, scale-to-zero) | Automatic local **SQLite** fallback (`aiosqlite`) when `DATABASE_URL` is unset so local/offline demos work instantly |
| **Clinical Language AI** | **Gemini API** via `google-genai >= 3.8.0` (`gemini-helium`) | Free Tier (Google AI Studio) | Strictly structured JSON → warm 5-language progress note; deterministic template fallback when offline or no `GEMINI_API_KEY` |
| **Pilot Distribution** | Optional Firebase App Distribution / Crashlytics | Free Spark Plan | Deferred to Phase 4 pilot APK release per PPT Slide 7 & 9 |

---

## 2. Workspace Directory Layout (Locked Once Approved)

```
FinalPhysioMirrorAI/
├── AGENTS.md                        # Master AI Constitution (always active)
├── .agents/rules/                   # Modular non-negotiable domain rules
├── docs/
│   └── SPEC_LOCK.md                 # Single Source of Truth schemas, protocols, APIs, cues
├── app/                             # Flutter cross-platform application (Web + Mobile)
│   ├── pubspec.yaml
│   ├── web/                         # Web host + MediaPipe Tasks Vision JS bridge
│   ├── assets/
│   │   ├── characters/              # Bespoke 2D illustrated rehab coach assets (6 protocols)
│   │   └── audio/                   # Optional lightweight cues (chime synthesized programmatically)
│   ├── lib/
│   │   ├── main.dart
│   │   ├── core/
│   │   │   ├── theme/               # Locked Warm Clinical Atelier tokens & typography
│   │   │   ├── models/              # Immutable Dart models matching SPEC_LOCK.md
│   │   │   ├── i18n/                # 5-language cue matrix & UI strings (EN/HI/TA/TE/KN)
│   │   │   └── services/            # Local storage, FastAPI client, WhatsApp card exporter
│   │   ├── biomechanics/            # Pure Dart deterministic engine (zero Flutter UI deps!)
│   │   │   ├── imu_deskew.dart      # R_x(-θ) · R_z(-φ) 3D rotation
│   │   │   ├── one_euro_filter.dart # Adaptive low-pass filter
│   │   │   ├── clinical_fsm.dart    # 5-state FSM + clinical priority queue + occlusion guard
│   │   │   └── protocols/           # All 6 orthopedic protocol calculators
│   │   ├── pose/                    # Platform-abstracted PoseStream (Web JS + Mobile MLKit)
│   │   ├── audio/                   # TTS voice coach, rising depth chime, voice abort listener
│   │   └── features/
│   │       ├── home/                # Elder-friendly Today's Rehab Plan + Protocol picker
│   │       ├── calibration/         # 10s Floor-Propped Setup + IMU Tilt Lock + Character Prep
│   │       ├── session/             # Patient Floor HUD + Live Camera + Cartoon Coach Guide
│   │       ├── summary/             # Post-session Pain VAS + 12 KB WhatsApp Doctor Card
│   │       └── clinician/           # Physician Dashboard + 7-Day Trends + Safe ROM Ceiling
│   └── test/                        # Unit & widget tests (IMU math, FSM, occlusion, widgets)
└── backend/                         # FastAPI Python backend managed with uv
    ├── pyproject.toml
    ├── .env.example                 # Never commit real secrets
    ├── app/
    │   ├── main.py                  # FastAPI app + Zero-Video Privacy middleware + CORS
    │   ├── config.py                # Env settings (DATABASE_URL, GEMINI_API_KEY, fallback)
    │   ├── db.py                    # Async SQLAlchemy (Neon Postgres or SQLite fallback)
    │   ├── models.py                # ORM tables (patients, prescriptions, sessions)
    │   ├── schemas.py               # Strict Pydantic v2 (extra="forbid") matching SPEC_LOCK.md
    │   ├── routes/                  # protocols, sessions, patients, reports, prescriptions
    │   └── services/
    │       ├── summary_ai.py        # google-genai (gemini-helium) + deterministic fallback
    │       └── doctor_card_svg.py   # Server-side <=12 KB SVG Doctor Card generator
    └── tests/                       # Pytest API, privacy middleware, and summary tests
```

---

## 3. Parallel Multi-Agent Ownership Map

When execution starts after plan approval, distribute work strictly by non-overlapping paths:

| Agent Role | Exclusive Write Ownership | Verification Gate |
| :--- | :--- | :--- |
| **Agent A: Biomechanics & Pose Core** | `app/lib/biomechanics/**`, `app/lib/pose/**`, `app/web/mediapipe_bridge.js`, `app/test/biomechanics/**` | `flutter test test/biomechanics` passes `<4°` tilt error, FSM, priority queue, and `<0.65` occlusion tests |
| **Agent B: Design System & Coach Characters** | `app/lib/core/theme/**`, `app/assets/characters/**`, `app/lib/features/home/**`, `app/lib/features/calibration/**`, shared character widgets | Visual asset inspection + `flutter analyze` zero warnings + responsive widget tests |
| **Agent C: Live Session HUD, Voice & Doctor Card** | `app/lib/audio/**`, `app/lib/core/i18n/**`, `app/lib/features/session/**`, `app/lib/features/summary/**` | Live camera HUD test + 5-language cue coverage + `≤12 KB` SVG/PNG card export check |
| **Agent D: FastAPI Backend, Neon DB & Clinician UI** | `backend/**`, `app/lib/core/services/api_client.dart`, `app/lib/features/clinician/**` | `uv run pytest` passes 100% including 415/413 zero-video middleware tests + live API integration |

---

## 4. Strict Coding Hygiene

- **Pure Biomechanics Layer**: `app/lib/biomechanics/` MUST NOT import `package:flutter/material.dart` or camera plugins — pure Dart only so it runs cleanly in headless unit tests at 1000+ FPS.
- **No Secrets in Git**: Never hardcode `DATABASE_URL` or `GEMINI_API_KEY`. Always read from environment variables and provide `.env.example`.
- **Clean Error States**: Every async action (camera permission denied, offline mode, missing API key, clinician sync error) MUST surface a calm, plain-language recovery path — never a raw stack trace or red Flutter error screen.
