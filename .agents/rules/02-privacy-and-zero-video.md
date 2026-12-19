---
description: Strict 100% Zero-Video Privacy, RAM-only frame processing, backend payload rejection, and 12 KB Doctor Card constraints.
---

# Rule 02: Zero-Video Privacy & Data Minimization

## 1. Volatile RAM-Only Camera Pipeline

Bedroom privacy is a foundational trust promise of PhysioMirror.
- Every camera frame (`YUV_420` / `ImageData` / `CVPixelBuffer`) MUST be processed strictly in transient volatile memory (RAM) for MediaPipe pose landmark extraction and immediately released (`<16 ms` frame lifetime).
- **STRICTLY FORBIDDEN** across the entire codebase (Flutter & FastAPI):
  - Saving camera frames or snapshots to device storage, temp directories, SharedPreferences, IndexedDB, SQLite, or Photo Gallery.
  - Recording video files (`startVideoRecording`, `MediaRecorder`, `MediaRecorder` JS API).
  - Encoding camera frames as Base64, JPEG, PNG, or WebP for network transmission.
  - Uploading any raw patient photo, silhouette image, or video to FastAPI, Neon Postgres, Firebase, or Gemini API.

---

## 2. Backend Zero-Video Enforcement (FastAPI Middleware)

The FastAPI backend MUST actively enforce zero-video privacy at the HTTP middleware and Pydantic schema layers:
- Reject any request to `/api/v1/*` with `Content-Type` starting with `image/`, `video/`, or `multipart/form-data` with HTTP `415 Unsupported Media Type` and body `{"error": "ZERO_VIDEO_POLICY", "detail": "Raw media uploads are strictly prohibited by PhysioMirror privacy policy."}`.
- Reject any JSON payload exceeding `32 KB` (`32,768 bytes`) on session/report endpoints with HTTP `413 Payload Too Large`.
- Validate all stored fields via strict Pydantic `extra="forbid"` schemas so undeclared binary/base64 blobs cannot sneak into the database.

---

## 3. The 12 KB WhatsApp Doctor Card Specification

The clinician handoff artifact shared via WhatsApp MUST obey strict data minimization:
- Contains ONLY:
  - Patient display alias/code & Rehab Phase label (e.g., `Post-ACL Week 4`).
  - Adherence summary (`6/7 Days`), Clean Reps vs. Compensated Reps.
  - Peak ROM Flexion/Abduction (`deg`) & week-over-week delta.
  - Primary fault rate & trend (e.g., `Valgus Rate: 9%, down from 28%`).
  - 7-day peak ROM vector trend chart.
  - L/R Asymmetry (`deg`) & Pain VAS delta (`4/10 -> 2/10`).
  - Short structured Gemma/Gemini or deterministic template clinical progress note (max 280 chars).
- **Target Size**: Encoded card image (crisp compact PNG/WebP/SVG card) or structured WhatsApp summary MUST stay lightweight (target **≤12 KB** compressed card payload / SVG, max `≤48 KB` rasterized fallback for WhatsApp image preview) so it transmits instantly on 2G/3G networks in Tier-2/3 India.
- Zero patient photographs or camera stills may ever appear on the Doctor Card.

---

## 4. Telemetry Transparency Badge

- During every active exercise session, the Patient Floor HUD MUST display an honest, non-deceptive privacy badge: `OFFLINE · 0 B UPLOADED` (updating to `SYNCED · METRICS ONLY` only when the user explicitly opts in to cloud clinician sync after a session ends).
- Network calls are strictly forbidden while a workout session state is `READY`, `ECCENTRIC`, `ISO_HOLD`, or `CONCENTRIC`.
