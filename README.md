# PhysioMirror — Offline-First Home Physiotherapy Coach

> Built for **Gemini Sprint 4 Hackathon** — an elder-first, 100% zero-video home physiotherapy companion designed for orthopedic rehabilitation at home with deterministic 3D pose biomechanics, regional Indian voice coaching, and 1-tap `≤12 KB` WhatsApp Doctor Cards.

---

## Key Capabilities

- **Zero-Tripod Floor Setup & 3D Gravity Deskew**: Prop a smartphone on the bedroom floor (`0°–20°` pitch). Every 33-joint 3D MediaPipe landmark (`pose_landmarker_full`) is deskewed with `p_world = R_x(-θ) · R_z(-φ) · p_cam`, filtered per-coordinate with meter-calibrated 1-Euro adaptive low-pass filters, and evaluated with singularity-free cross-product `atan2` angles.
- **Strict 5-State Deterministic Clinical FSM (Zero LLM Math)**: Runs `IDLE → READY → ECCENTRIC → ISO_HOLD → CONCENTRIC → READY` (plus `<150 ms` emergency `ABORTED` halt via `"Stop"` / `"रुको"` or 64 dp on-screen button) with a Clinical Priority Queue (`Pain ROM Limit > Primary Joint Alignment > Postural Compensation > Fast Drop`).
- **6 Locked High-Burden Orthopedic Protocols**:
  1. **Standing Hip Abduction** *(default featured protocol)* — Hip Recovery
  2. **Mini / Box Squat (45–90°)** — Post-ACL & Knee OA
  3. **Terminal Knee Extension** — Total Knee Replacement
  4. **Shoulder Abduction** — Frozen Shoulder
  5. **Glute Bridge** — Lower-Back Rehab
  6. **Single-Leg Stance** — Ankle Sprain & Elderly Fall Prevention
- **Loose-Clothing Occlusion Safety (`visibility < 0.65`)**: Immediately pauses fault scoring for Indian home attire (kurta, salwar, saree) and speaks calm guidance once per occlusion episode without repetitive nagging.
- **Guided Rehab Studio & Animated Coach Mira**: Interactive split-view studio pairing 60 FPS articulated cartoon Coach Mira + live phase-synced Step 1–3 cues alongside the live 33-joint IMU-deskewed skeleton mirror and Target ROM / Safe Limit gauge.
- **5-Language Full UI & Natural Neural Voice Coaching**: Instant full-app localization and flowing female neural Indian voice coaching in **English, हिन्दी (Hindi), தமிழ் (Tamil), తెలుగు (Telugu), and ಕನ್ನಡ (Kannada)** with automatic offline browser fallback.
- **100% Zero-Video Privacy**: Camera frames stay strictly in volatile RAM (`<16 ms`) and are never recorded, written to disk, or uploaded. FastAPI middleware actively blocks media uploads (`415`) and payloads `>32 KB` (`413`).
- **1-Tap `≤12 KB` WhatsApp Doctor Card & Physician Console**: Generates an ultra-lightweight SVG clinician report card (~7 KB) and allows physicians to review 7-day ROM trends, fault breakdowns, and update each patient's **Safe ROM Ceiling** live.
- **Ask Mira AI Care Assistant**: Built-in non-diagnostic patient Q&A guide with immediate sharp-pain red-flag escalation.

---

## Project Structure

```text
├── app/                     # Flutter Web / Android / iOS application
│   ├── assets/characters/   # Bespoke 2D Coach Mira illustrations (all 6 protocols)
│   ├── lib/
│   │   ├── audio/           # Neural TTS + offline fallback + anti-nagging cadence engine
│   │   ├── biomechanics/    # Deterministic 3D IMU deskew, 1-Euro filter, 5-state FSM
│   │   ├── core/            # Warm Clinical Atelier theme, 5-lang i18n, models, Coach Mira
│   │   ├── features/        # Splash, Home, Floor Calibration, Guided Studio & Live HUD, Doctor Card, Physician Console, Ask Mira AI
│   │   └── pose/            # Live RAM-only MediaPipe Web bridge + 30 FPS demo generator
│   ├── web/                 # MediaPipe pose_landmarker_full JS bridge + boot splash
│   └── test/                # 25 automated biomechanics, cadence, splash & responsive UI tests
├── backend/                 # FastAPI Python backend (SQLite local default, Neon Postgres ready)
│   ├── app/                 # Zero-video privacy guard, REST routes, SVG Doctor Card, neural TTS, Gemini/offline summary service
│   └── tests/               # 23 pytest verification suites
├── docs/SPEC_LOCK.md        # Locked clinical protocols, JSON schemas, and API contracts
└── AGENTS.md                # AI Governance, clinical safety & privacy constitution
```

---

## Quickstart

### 1. Start the FastAPI Backend (`http://127.0.0.1:8000`)

```bash
cd backend
uv sync
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000
```

> Runs 100% locally out of the box using SQLite (`physiomirror.db`) with deterministic 5-language clinical summaries. Optionally copy `backend/.env.example` to `backend/.env` to configure `GEMINI_API_KEY` or `DATABASE_URL` (Neon Postgres).

### 2. Run the Flutter Web App (`http://127.0.0.1:8088`)

```bash
cd app
flutter pub get
flutter build web --release --no-wasm-dry-run
python3 -m http.server 8088 --bind 127.0.0.1 --directory build/web
```

Or run directly in Chrome with hot reload:

```bash
cd app
flutter run -d chrome
```

---

## Running Automated Tests

```bash
# Backend verification (23 tests: API schemas, zero-video 415/413 guard, <=12 KB SVG card)
cd backend && uv run pytest

# Frontend verification (25 tests: 3D IMU deskew, 6-protocol FSM, anti-nagging voice cadence, splash & Desktop/Mobile UI)
cd app && flutter test
```

---

## Clinical Disclaimer

PhysioMirror is an adherence and form-guidance aid for clinician-prescribed home physiotherapy routines. It does not diagnose medical conditions, prescribe exercises, or override a physician's Safe ROM Ceiling.
