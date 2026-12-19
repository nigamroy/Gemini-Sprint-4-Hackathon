---
description: Master AI Governance, Clinical Safety, Privacy, Design, and Architecture Constitution for PhysioMirror. Always active for all agents and subagents in this repository.
---

# PhysioMirror — Master AI Governance & Anti-Hallucination Constitution

> **STOP AND READ BEFORE WRITING ANY CODE OR ASSET.**
> Every agent, subagent, and contributor working inside this workspace MUST obey these rules without exception. No optimization, shortcut, or demo hack may bypass them.

## 1. Ground-Truth Product Identity

**PhysioMirror** is an **offline-first home physiotherapy coach** designed for recovering orthopedic patients and elderly users (especially Indian households) performing clinician-prescribed exercises at home:
- **Setup**: Smartphone propped on the bedroom floor against a wall or water bottle (5–6 ft clearance, 0°–20° pitch tilt). No tripod, no wearables.
- **Core Loop**:
  1. **Floor Calibration (10s)**: 6-axis IMU reads tilt angle automatically; once full body is framed, confirmation cue (2x rear flashlight blink on mobile + audio chime) signals start.
  2. **Eyes-Free Live Guidance**: On-device 33-joint 3D pose tracking (30–60 FPS), warm 2D illustrated coach character demonstrating target form, rising-pitch depth chime, and `<120 ms` regional voice coaching in **English, Hindi, Tamil, Telugu, and Kannada**.
  3. **1-Tap Clinician Handoff**: Generates a crisp **≤12 KB WhatsApp Doctor Card** (metrics, 7-day ROM trend, valgus rate, Pain VAS delta, structured progress note) and optionally syncs structured telemetry JSON to the Physician Portal.
- **Scope**: Strictly **6 high-burden orthopedic protocols** (defined in `docs/SPEC_LOCK.md`). Do not invent extra protocols or generic gym workouts.

---

## 2. The 10 Inviolable Laws (Anti-Hallucination Guardrails)

1. **Deterministic Biomechanics Only (Zero LLM Math)**:
   - Joint angles, rep counts, hold timers, valgus deviation, trunk lean, and velocity MUST be computed exclusively by the deterministic Dart kinematics engine (`BiomechanicsEngine`) using 3D IMU deskew + 1-Euro filter + 5-state FSM.
   - **FORBIDDEN**: Asking any LLM (Gemini, Gemma, etc.) to calculate angles, count reps, classify live frames, or judge form.
2. **100% Zero-Video Privacy (RAM-Only Vision)**:
   - Camera frames MUST remain strictly in volatile RAM and be discarded within `<16 ms` after landmark extraction.
   - **FORBIDDEN**: Recording video, saving frames to disk/gallery, sending images/video/base64 frames to FastAPI, Neon, Firebase, or Gemini.
3. **Clinical Safety & Non-Diagnostic Boundary**:
   - PhysioMirror is strictly an **adherence and form-guidance aid for clinician-prescribed routines**. It NEVER diagnoses conditions, NEVER prescribes new exercises, and NEVER overrides a clinician's **Safe ROM Ceiling**.
   - Single-word emergency voice abort (`"Stop"` / `"रुको"`) and large on-screen STOP control MUST halt any active set immediately (`<150 ms`).
4. **Strict Clinical Priority Queue**:
   - When multiple form issues occur simultaneously, emit ONLY the highest-priority cue in this exact order:
     `1. Pain ROM Limit (Safe ROM Ceiling)` > `2. Primary Joint Alignment (Knee Valgus / Trap Shrug)` > `3. Postural Compensation (Trunk Lean / Lumbar Arch)` > `4. Tempo Violation (Fast Drop)`.
5. **Loose-Clothing Occlusion Safety (`visibility < 0.65`)**:
   - If any active protocol landmark has `visibility < 0.65` (e.g., kurta, salwar, saree, backlit room), **PAUSE** fault scoring immediately. NEVER shout false form errors. Emit a calm prompt to turn to a 30° diagonal stance.
6. **100% Offline-First Operation**:
   - The complete patient workout loop (pose tracking, IMU deskew, 5-state FSM, voice coaching, depth chime, local session storage, and 12 KB Doctor Card rendering) MUST work with zero internet connection (Airplane Mode). Cloud sync and Gemini summaries are strictly optional/gracefully degraded to local deterministic templates.
7. **Human-Crafted, Elder-First Design (Zero AI Slop)**:
   - Follow `.agents/rules/03-design-system-and-elder-ux.md` strictly. Warm porcelain clinical canvas (`#FAF9F5`), clinical spruce (`#11644D`), terracotta alerts (`#C84B24`), `56–64 dp` touch targets, `72–96 sp` floor-readable HUD numerals, and bespoke 2D illustrated cartoon rehab coach characters.
   - **FORBIDDEN**: Generic dark-mode neon gradients, cluttered dashboard cards, purple-blue SaaS templates, tiny unreadable text, or unstyled Material defaults.
8. **Locked Schema & API Contract**:
   - Every model, JSON key, protocol ID, landmark index, and REST endpoint MUST match `docs/SPEC_LOCK.md` verbatim. Never invent undocumented fields or rename keys without updating `docs/SPEC_LOCK.md` first.
9. **No Deprecated SDKs, Models, or Fabricated Data**:
   - Python Gemini calls MUST use `google-genai` (`>= 3.8.0`) with `gemini-helium`. NEVER use deprecated `google-generativeai` or legacy `gemini-1.5-*` / `gemini-2.0-*` / `gemini-2.5-*` models.
   - Never fabricate fake live sensor values when claiming live tracking is active; if running in Web Desktop Simulation Mode (no physical gyro), clearly label the IMU tilt control as `"Simulated IMU Tilt (Desktop Demo)"`.
10. **Verify Before Reporting Done**:
    - Every code change MUST be verified with automated tests (`flutter test`, `flutter analyze`, `pytest`, static schema checks) and visual inspection of running screens before claiming completion. Never assume code compiles or tests pass without executing them.

---

## 3. Mandatory Domain Rule Files

Before editing files in a domain, read the corresponding rule file and `docs/SPEC_LOCK.md`:

| Domain | Required Reading |
| :--- | :--- |
| Biomechanics, Pose Math, FSM, 6 Protocols, Safety | `.agents/rules/01-clinical-safety-and-biomechanics.md` |
| Camera Frames, Privacy, Storage, WhatsApp Card | `.agents/rules/02-privacy-and-zero-video.md` |
| Flutter UI, Typography, Colors, Coach Character, Accessibility | `.agents/rules/03-design-system-and-elder-ux.md` |
| Stack, Folder Layout, FastAPI, Neon DB, Multi-Agent Ownership | `.agents/rules/04-architecture-and-tech-stack.md` |
| Exact JSON Schemas, Endpoints, Protocol Params, 5-Lang Cues | `docs/SPEC_LOCK.md` |

---

## 4. Multi-Agent Coordination Protocol

When tasks are distributed across parallel subagents:
- Each agent owns ONLY its assigned directory boundary (defined in `.agents/rules/04-architecture-and-tech-stack.md`).
- Never modify `docs/SPEC_LOCK.md` or `.agents/rules/*.md` from a worker subagent; escalate contract changes to the coordinator.
- Always run domain-local verification (`dart test` / `flutter analyze` / `uv run pytest`) before reporting completion.
