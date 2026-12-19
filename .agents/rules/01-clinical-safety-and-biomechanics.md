---
description: Strict mathematical, biomechanical, FSM, occlusion, and clinical safety rules for PhysioMirror. Zero-hallucination enforcement.
---

# Rule 01: Clinical Safety & Deterministic Biomechanics

## 1. Gyro-Calibrated 3D Coordinate Deskew (Non-Negotiable Formula)

A smartphone leaning back on a floor (`pitch = θ`, `roll = φ`) distorts 2D joint angles by up to `±18°`.
Every 3D world landmark vector `p_cam = [x, y, z]^T` from MediaPipe Pose Landmarker (33 joints) MUST be transformed into gravity-aligned world coordinates before ANY angle calculation:

```
p_world = R_x(-θ) · R_z(-φ) · p_cam
```

Where:
- `θ` (pitch, radians): backward tilt angle of the phone screen from vertical gravity (`0°` to `+25°` typical floor lean).
- `φ` (roll, radians): lateral tilt angle of the phone from horizontal level.
- `R_x(-θ)`:
  ```
  [ 1,       0,        0      ]
  [ 0,  cos(-θ), -sin(-θ)     ]
  [ 0,  sin(-θ),  cos(-θ)     ]
  ```
- `R_z(-φ)`:
  ```
  [ cos(-φ), -sin(-φ), 0 ]
  [ sin(-φ),  cos(-φ), 0 ]
  [   0,        0,     1 ]
  ```
- **Accuracy Target**: Unit tests MUST verify `< 4.0°` absolute error across `0°–20°` pitch tilt on synthetic ground-truth joint geometry.
- **Gravity Reference**: Use Android `TYPE_ROTATION_VECTOR` (100 Hz fused 6-axis IMU) or accelerometer+gyro complementary filter (`sensors_plus`). On Flutter Web (desktop demo without hardware IMU), provide an explicitly labeled `Simulated Floor Tilt (0°–20°)` calibration slider that feeds the EXACT same `R_x(-θ)·R_z(-φ)` pipeline.

---

## 2. 1-Euro Adaptive Low-Pass Filter

Raw 3D pose landmarks jitter during isometric holds (`ISO_HOLD`), causing false rep transitions or noisy ROM readouts.
- Apply an independent **1-Euro Filter** to each active landmark coordinate `(x, y, z)` (or smoothed primary joint angle):
  - Default parameters: `minCutoff = 1.0 Hz`, `beta = 0.007`, `dCutoff = 1.0 Hz`.
  - Guarantees smooth holds at low angular velocity while preserving fast response (`<50 ms` lag) to detect `Fast Drop` faults.
- Reset filter state whenever a new protocol starts, after an abort, or after an occlusion pause exceeding `1.5 s`.

---

## 3. Strict 5-State Deterministic Clinical FSM

Every exercise protocol MUST run inside this exact 5-state deterministic finite state machine:

1. `IDLE` — Camera initializing, IMU tilt calibrating, or patient not yet framed at 5–6 ft clearance. No reps counted.
2. `READY` — Full body framed (`visibility >= 0.65` on required landmarks), joint in neutral starting posture. Ready to begin descent/lift.
3. `ECCENTRIC` — Controlled movement toward peak rehab target angle (e.g., knee flexing toward target depth, arm abducting upward, hips lifting in bridge). Monitors velocity (`Fast Drop`) and alignment (`Valgus` / `Trunk Lean`).
4. `ISO_HOLD` — Target therapeutic ROM band reached; holds steadily for clinician-prescribed `holdDurationSec` (e.g., `1.5 s`–`3.0 s` or `10.0 s` for Single-Leg Stance). Bouncing out early invalidates clean hold.
5. `CONCENTRIC` — Controlled return to `READY` neutral posture. Reaching `READY` completes the rep:
   - If zero faults occurred during the rep → `cleanReps += 1` + positive chime/cue.
   - If a non-abort compensation occurred (e.g., Valgus, Trunk Lean, Fast Drop) → `compensatedReps += 1` + logged in session fault breakdown.

**Emergency Halt State (`ABORTED`)**:
- Triggered immediately (`<150 ms`) by:
  1. Single-word voice abort (`"Stop"`, `"रुको"`, `"Ruko"`, `"நிறுத்து"`, `"ఆపండి"`, `"ನಿಲ್ಲಿಸಿ"`), OR
  2. Tapping the large on-screen `STOP` button, OR
  3. Critical breach of clinician **Safe ROM Ceiling** (`angle > safeRomCeiling + 3°` hysteresis guard).
- Halts tracking, silences depth chime, speaks calm stop confirmation, and prompts a quick Pain Check (VAS 0–10).

---

## 4. Clinical Priority Queue (Collision Resolution)

If multiple faults occur in the same frame, the engine MUST suppress lower-priority alerts and dispatch ONLY the highest-priority fault with a minimum per-cue cooldown (`2.5 s`) except Priority 1 (`0.8 s` immediate safety alert):

| Priority | Fault Code | Trigger | Mandatory Action |
| :---: | :--- | :--- | :--- |
| **1 (Highest)** | `PAIN_ROM_LIMIT` | Measured joint angle exceeds clinician's `safeRomCeilingDeg` | Immediate voice warning + amber/terracotta flash + guard surgical graft |
| **2** | `PRIMARY_ALIGNMENT` | Knee valgus (`> 8°` inward collapse), trap shrug (`> 12°` shoulder elevation), or pelvic drop (`> 10°`) | Immediate spoken correction (`<120 ms` latency), flag rep as compensated |
| **3** | `POSTURAL_COMPENSATION` | Forward/lateral trunk lean (`> 15°`) or lumbar hyperextension arch (`> 14°`) | Spoken posture cue, flag rep as compensated |
| **4 (Lowest)** | `FAST_DROP` | Angular velocity exceeds protocol safe eccentric speed (`> 75°/s`) | Spoken tempo cue ("Slow down smoothly"), flag rep as compensated |

---

## 5. Loose-Clothing & Backlit Bedroom Guard (`visibility < 0.65`)

Indian home attire (kurta, salwar, dupatta, saree, loose trousers) and bright bedroom windows frequently occlude knees or hips.
- Before running fault rules on any frame, verify `landmark.visibility >= 0.65` for ALL required landmarks of the active protocol.
- If ANY required landmark has `visibility < 0.65`:
  - **PAUSE** fault scoring immediately (do NOT trigger valgus, lean, or fast-drop alerts).
  - Display calm status pill: `"Adjusting view — turn slightly sideways (30°)"`.
  - Speak occlusion guidance at most once every `6 seconds`.
  - Lock camera exposure/auto-focus metering onto the torso bounding box on mobile (`CameraX` / `camera` exposure point).

---

## 6. Medical Safety & Zero-Hallucination Policy

- **Never Diagnose**: Copy and AI summaries MUST NEVER output medical diagnoses (e.g., "You have an ACL tear", "Your arthritis is worsening").
- **Never Prescribe**: The app MUST NEVER invent new exercises, increase target reps beyond the physician's prescription, or raise the `safeRomCeilingDeg` automatically.
- **No LLM in the Real-Time Loop**: Gemini/Gemma is ONLY permitted in the post-session / weekly clinician summary pipeline and receives ONLY validated structured JSON (`SessionTelemetrySummary`), NEVER raw landmarks, raw video, or unvalidated angles.
- **Required Persistent Disclaimer**: Show a concise, clear note on onboarding and Doctor Card footer: `"Adherence & form guidance aid for clinician-prescribed physiotherapy. Not a diagnostic or medical prescription device."`
