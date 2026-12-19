# PhysioMirror — Single Source of Truth Specification (`SPEC_LOCK`)

> **LOCKED CONTRACT — DO NOT DEVIATE.**
> All Flutter models, Dart biomechanics calculators, FastAPI Pydantic schemas, Neon Postgres tables, and localized voice cues MUST conform verbatim to this document.

---

## 1. Canonical MediaPipe 33-Landmark Indices Used

| Index | Landmark Name | Used In Protocols |
| :---: | :--- | :--- |
| `11`, `12` | `left_shoulder`, `right_shoulder` | Shoulder Abduction, Trunk Lean (all standing), Glute Bridge |
| `13`, `14` | `left_elbow`, `right_elbow` | Shoulder Abduction |
| `15`, `16` | `left_wrist`, `right_wrist` | Shoulder Abduction |
| `23`, `24` | `left_hip`, `right_hip` | All 6 protocols |
| `25`, `26` | `left_knee`, `right_knee` | Mini Squat, Terminal Knee Ext, Glute Bridge, Standing Hip Abd, Single-Leg Stance |
| `27`, `28` | `left_ankle`, `right_ankle` | Mini Squat, Terminal Knee Ext, Standing Hip Abd, Single-Leg Stance |
| `31`, `32` | `left_foot_index`, `right_foot_index` | Knee Valgus alignment plane (Mini Squat) |

**Occlusion Rule**: Every required landmark for the active protocol MUST satisfy `visibility >= 0.65`. If any required landmark drops below `0.65`, pause fault scoring and emit `OCCLUSION_DIAGONAL_PROMPT`.

---

## 2. The 6 Locked Clinical Protocols

### Protocol 1: `mini_box_squat`
- **Display Name**: Mini / Box Squat (45–90°)
- **Clinical Indication**: Post-ACL & Knee OA · Valgus & Depth Guard
- **Primary Angle**: Knee flexion (`0°` = straight standing leg, `90°` = thighs parallel; computed as `180° - angle(hip, knee, ankle)` after 3D IMU deskew).
- **Required Landmarks**: `[11, 12, 23, 24, 25, 26, 27, 28, 31, 32]`
- **Target ROM Band**: `45°` – `85°` (clinician adjustable)
- **Default Safe ROM Ceiling**: `95°` (Priority 1 alert if exceeded)
- **ISO Hold Duration**: `1.5 s`
- **Default Prescription**: `12 reps × 3 sets`
- **Fault Thresholds**:
  - Priority 1 (`PAIN_ROM_LIMIT`): Knee flexion `> safe_rom_ceiling_deg`
  - Priority 2 (`PRIMARY_ALIGNMENT` — Knee Valgus): Medial knee displacement inward from hip-ankle frontal plane `> 8.0°`
  - Priority 3 (`POSTURAL_COMPENSATION` — Trunk Lean): Torso forward lean from gravity vertical `> 25.0°`
  - Priority 4 (`FAST_DROP`): Eccentric flexion angular velocity `> 75.0°/s`
- **Patient 3-Step Guide**:
  1. Stand shoulder-width apart facing the propped phone, 5–6 feet back.
  2. Bend your knees slowly as if sitting toward a chair until you hear the chime.
  3. Hold steadily while keeping knees lined up over your toes, then rise smoothly.

### Protocol 2: `terminal_knee_extension`
- **Display Name**: Terminal Knee Extension
- **Clinical Indication**: Total Knee Replacement · Lockout & Hold
- **Primary Angle**: Knee extension angle (`180°` = full straight lockout; measured via `angle(hip, knee, ankle)` in gravity-deskewed 3D space).
- **Required Landmarks**: `[23, 24, 25, 26, 27, 28]`
- **Target ROM Band**: `170°` – `180°` (starting from ~`140°` soft bend)
- **Default Safe ROM Ceiling**: `183°` (prevents painful hyperextension)
- **ISO Hold Duration**: `3.0 s`
- **Default Prescription**: `15 reps × 3 sets`
- **Fault Thresholds**:
  - Priority 1 (`PAIN_ROM_LIMIT`): Knee angle `> safe_rom_ceiling_deg` (hyperextension guard)
  - Priority 2 (`PRIMARY_ALIGNMENT` — Incomplete Lockout Bounce): Oscillating `> 6°` during `ISO_HOLD`
  - Priority 3 (`POSTURAL_COMPENSATION` — Hip Hitch / Trunk Sway): Pelvis/torso tilt `> 12.0°`
  - Priority 4 (`FAST_DROP`): Return flexion velocity `> 70.0°/s`
- **Patient 3-Step Guide**:
  1. Sit or stand comfortably sideways so your full leg is clearly visible.
  2. Gently tighten your thigh muscle to straighten your knee smoothly.
  3. Hold straight for 3 slow seconds until the bell chimes, then relax slowly.

### Protocol 3: `shoulder_abduction`
- **Display Name**: Shoulder Abduction
- **Clinical Indication**: Frozen Shoulder · Trap Shrug & Lean Guard
- **Primary Angle**: Glenohumeral abduction (`0°` = arm resting at side, `90°` = horizontal; `angle(hip, shoulder, elbow)` in gravity-aligned frontal plane).
- **Required Landmarks**: `[11, 12, 13, 14, 15, 16, 23, 24]`
- **Target ROM Band**: `75°` – `120°` (clinician adjustable for frozen shoulder stage)
- **Default Safe ROM Ceiling**: `130°`
- **ISO Hold Duration**: `2.0 s`
- **Default Prescription**: `10 reps × 3 sets`
- **Fault Thresholds**:
  - Priority 1 (`PAIN_ROM_LIMIT`): Abduction angle `> safe_rom_ceiling_deg`
  - Priority 2 (`PRIMARY_ALIGNMENT` — Trap Shrug): Active shoulder elevation relative to contralateral shoulder line `> 10.0°`
  - Priority 3 (`POSTURAL_COMPENSATION` — Lateral Trunk Lean): Torso side-bend away from lifted arm `> 12.0°`
  - Priority 4 (`FAST_DROP`): Arm lowering speed `> 80.0°/s`
- **Patient 3-Step Guide**:
  1. Stand tall facing the phone with both arms relaxed at your sides.
  2. Raise your affected arm out to the side slowly with thumb pointing up.
  3. Keep your shoulders relaxed and down away from your ears, hold, and lower slowly.

### Protocol 4: `glute_bridge`
- **Display Name**: Glute Bridge
- **Clinical Indication**: Lower-Back Rehab · Lumbar Arch Guard
- **Primary Angle**: Hip extension angle (`angle(shoulder, hip, knee)` in sagittal side view; neutral floor lie ~`125°`, full safe bridge ~`170°–180°`).
- **Required Landmarks**: `[11, 12, 23, 24, 25, 26, 27, 28]`
- **Target ROM Band**: `165°` – `178°`
- **Default Safe ROM Ceiling**: `185°` (Lumbar hyperextension ceiling)
- **ISO Hold Duration**: `3.0 s`
- **Default Prescription**: `12 reps × 3 sets`
- **Fault Thresholds**:
  - Priority 1 (`PAIN_ROM_LIMIT`): Hip angle `> safe_rom_ceiling_deg` (lumbar over-arch)
  - Priority 2 (`PRIMARY_ALIGNMENT` — Pelvic Sag / Asymmetry): Left/right hip vertical drop difference `> 8.0°`
  - Priority 3 (`POSTURAL_COMPENSATION` — Lumbar Arch): Mid-back flare beyond shoulder-hip-knee straight line `> 10.0°`
  - Priority 4 (`FAST_DROP`): Hip lowering speed `> 65.0°/s`
- **Patient 3-Step Guide**:
  1. Lie on a mat sideways to the phone with knees bent and feet flat on the floor.
  2. Press through your heels to lift your hips into one straight line from shoulders to knees.
  3. Avoid over-arching your lower back; hold for 3 seconds and lower gently.

### Protocol 5: `standing_hip_abduction`
- **Display Name**: Standing Hip Abduction
- **Clinical Indication**: Hip Recovery · Lateral Torso Lean Guard
- **Primary Angle**: Hip abduction away from vertical plumb line (`0°` = standing neutral, `30°–40°` = target side lift; computed from gravity vertical vector and `hip → ankle` vector).
- **Required Landmarks**: `[11, 12, 23, 24, 25, 26, 27, 28]`
- **Target ROM Band**: `25°` – `40°`
- **Default Safe ROM Ceiling**: `48°`
- **ISO Hold Duration**: `2.0 s`
- **Default Prescription**: `12 reps × 2 sets`
- **Fault Thresholds**:
  - Priority 1 (`PAIN_ROM_LIMIT`): Abduction angle `> safe_rom_ceiling_deg`
  - Priority 2 (`PRIMARY_ALIGNMENT` — Pelvic Hike): Contralateral hip drop/hike `> 9.0°`
  - Priority 3 (`POSTURAL_COMPENSATION` — Lateral Torso Lean): Upper body leaning sideways `> 12.0°`
  - Priority 4 (`FAST_DROP`): Leg return velocity `> 75.0°/s`
- **Patient 3-Step Guide**:
  1. Stand facing the phone; keep a sturdy chair beside you for light fingertip balance.
  2. Lift your straight leg smoothly out to the side without tilting your upper body.
  3. Hold briefly at the chime, then bring your leg back slowly with control.

### Protocol 6: `single_leg_stance`
- **Display Name**: Single-Leg Stance
- **Clinical Indication**: Ankle Sprain & Elderly Fall Prevention
- **Primary Metric**: Balance stability hold duration (`ISO_HOLD` timer) while non-stance ankle is elevated above stance ankle (`Δy > 0.08 m`) and torso sway stays within safe corridor.
- **Required Landmarks**: `[11, 12, 23, 24, 25, 26, 27, 28]`
- **Target ROM / Hold Band**: Sway `< 8°`, Hold Target `10.0 s` per rep
- **Default Safe ROM Ceiling**: `18°` lateral sway (safety halt warning to step down near chair)
- **ISO Hold Duration**: `10.0 s`
- **Default Prescription**: `5 holds × 2 sets`
- **Fault Thresholds**:
  - Priority 1 (`PAIN_ROM_LIMIT` — Fall Sway Guard): Lateral torso sway `> safe_rom_ceiling_deg` (`18°`) -> `"Step down safely and steady yourself"`
  - Priority 2 (`PRIMARY_ALIGNMENT` — Trendelenburg Pelvic Drop): Hip line tilt `> 10.0°`
  - Priority 3 (`POSTURAL_COMPENSATION` — Trunk Lean): Torso lean `> 12.0°`
  - Priority 4 (`FAST_DROP` — Foot Touchdown): Early foot drop before hold completes
- **Patient 3-Step Guide**:
  1. Stand facing the phone next to a stable chair or kitchen counter.
  2. Gently lift one foot a few inches off the floor and fix your eyes straight ahead.
  3. Hold calmly until the bell chimes; touch the chair anytime if you feel unsteady.

---

## 3. Shared Data Contracts (JSON Schemas)

### 3.1 `SessionTelemetrySummary` (`POST /api/v1/sessions`)
Maximum serialized size: **≤ 12 KB** (`12,288 bytes`). Strictly `extra="forbid"`. Zero media fields.

```json
{
  "session_id": "uuid-v4",
  "patient_id": "pat_ramesh_01",
  "protocol_id": "mini_box_squat",
  "completed_at": "2026-12-19T13:15:00Z",
  "duration_sec": 245,
  "language_code": "hi",
  "imu_pitch_deg": 17.4,
  "imu_roll_deg": 0.6,
  "clean_reps": 10,
  "compensated_reps": 2,
  "target_reps": 12,
  "peak_rom_deg": 88.4,
  "avg_hold_sec": 1.6,
  "lr_asymmetry_deg": 3.2,
  "pain_vas_before": 4,
  "pain_vas_after": 2,
  "aborted": false,
  "abort_reason": null,
  "fault_counts": {
    "PAIN_ROM_LIMIT": 0,
    "PRIMARY_ALIGNMENT": 2,
    "POSTURAL_COMPENSATION": 0,
    "FAST_DROP": 0
  },
  "occlusion_pause_count": 1,
  "offline_recorded": true
}
```

### 3.2 `ClinicianPrescription` (`PATCH /api/v1/patients/{patient_id}/prescriptions/{protocol_id}`)
```json
{
  "patient_id": "pat_ramesh_01",
  "protocol_id": "mini_box_squat",
  "rehab_phase_label": "Post-ACL Week 4",
  "target_reps": 12,
  "target_sets": 3,
  "target_rom_min_deg": 45.0,
  "target_rom_max_deg": 85.0,
  "safe_rom_ceiling_deg": 95.0,
  "hold_duration_sec": 1.5,
  "clinician_note": "Focus on smooth tempo; keep knee aligned over 2nd toe.",
  "updated_at": "2026-12-19T13:20:00Z"
}
```

### 3.3 `ClinicalSummaryResponse` (`POST /api/v1/reports/summary`)
```json
{
  "patient_id": "pat_ramesh_01",
  "language_code": "hi",
  "source": "gemini-helium | deterministic-offline-fallback",
  "patient_encouragement": "बहुत बढ़िया प्रगति! इस सप्ताह आपने 6 में से 7 दिन अभ्यास किया और आपका घुटना पहले से अधिक स्थिर है।",
  "clinician_note": "Week 4 Post-ACL: 88% clean reps (164/186). Peak flexion improved +12.1° to 88.4°; valgus dropped 28% -> 9%. Pain VAS reduced 4 -> 2.",
  "safety_disclaimer": "Adherence & form guidance aid for clinician-prescribed physiotherapy. Not a diagnostic or medical prescription device."
}
```

### 3.4 `AssistantChatRequest` / `AssistantChatResponse` (`POST /api/v1/assistant/chat`)
Strictly non-diagnostic patient help assistant for setup, floor-propped tilt calibration, loose-clothing tips, prescribed exercise steps, safety stop guidance, and WhatsApp Doctor Card sharing. NEVER diagnoses, NEVER prescribes new exercises, NEVER computes joint angles.

Request:
```json
{
  "patient_id": "pat_ramesh_01",
  "language_code": "en",
  "protocol_id": "mini_box_squat",
  "message": "How far should I stand from the phone on the floor?",
  "history": [
    {"role": "user", "text": "Hello"},
    {"role": "assistant", "text": "Namaste! I am Mira, your PhysioMirror guide. How can I help with your prescribed exercises today?"}
  ]
}
```

Response:
```json
{
  "reply": "Prop your phone against a wall or water bottle on the floor and step back 5 to 6 feet so your head to feet fit inside the frame. Once framed, you will hear a chime and see the green calibration lock.",
  "language_code": "en",
  "source": "gemini-helium | deterministic-offline-fallback",
  "suggested_prompts": [
    "Why did it pause for loose clothes?",
    "How do I stop during pain?",
    "How do I send my report on WhatsApp?"
  ],
  "safety_escalated": false,
  "safety_disclaimer": "Guidance aid only — contact your physiotherapist for medical advice or new pain."
}
```

---

## 4. FastAPI Endpoint Contract

Base URL (local dev): `http://127.0.0.1:8000`

| Method | Path | Purpose | Status Codes |
| :--- | :--- | :--- | :--- |
| `GET` | `/health` | Health check + DB mode (`neon-postgres` or `local-sqlite`) + Privacy Policy active flag | `200` |
| `GET` | `/api/v1/protocols` | Returns all 6 locked orthopedic protocols with defaults & landmark specs | `200` |
| `POST` | `/api/v1/sessions` | Stores a validated `SessionTelemetrySummary` (`≤12 KB`, zero media) | `201`, `413`, `415`, `422` |
| `GET` | `/api/v1/patients/{patient_id}/progress` | Returns 7-day ROM trend, adherence (`days/7`), clean vs compensated reps, valgus rate delta, L/R asymmetry, Pain VAS delta, and prescriptions | `200`, `404` |
| `PATCH` | `/api/v1/patients/{patient_id}/prescriptions/{protocol_id}` | Physician updates Safe ROM Ceiling, target reps/sets, hold time, and note | `200`, `404`, `422` |
| `POST` | `/api/v1/reports/summary` | Generates warm multilingual patient summary + concise clinician note from structured JSON only (`gemini-helium` + deterministic offline fallback) | `200`, `404` |
| `POST` | `/api/v1/assistant/chat` | Non-diagnostic multilingual Help Assistant chatbot (`gemini-helium` + rich deterministic 5-language offline knowledge base; red-flag pain escalation) | `200`, `422` |
| `GET` | `/api/v1/patients/{patient_id}/doctor-card.svg` | Generates crisp, self-contained **≤12 KB** vector WhatsApp Doctor Card SVG (zero patient imagery) | `200`, `404` |

**Seeded Demo Clinician Data**: On first startup with an empty DB, automatically seed realistic Week 4 Post-ACL demo history for patient `pat_ramesh_01` (**Ramesh Sharma, 62y — Post-ACL Week 4**, Dr. Meera Nair PT) matching Slide 6 metrics (`6/7 Days`, `164 clean reps / 22 compensated`, Peak Flexion `88.4° (+12.1° vs Wk 3)`, Valgus Rate `9% (down from 28%)`, L/R Asymmetry `3.2°`, Pain VAS `4/10 -> 2/10`) so both the Patient Home and Physician Report views are rich and verifiable immediately while seamlessly incorporating every newly recorded live workout session!

---

## 5. Locked 5-Language Clinical Voice Cue Matrix (`EN`, `HI`, `TA`, `TE`, `KN`)

| Cue Key | English (`en-IN`) | Hindi (`hi-IN`) | Tamil (`ta-IN`) | Telugu (`te-IN`) | Kannada (`kn-IN`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `CALIBRATED_READY` | Full body framed. You may begin. | पूरा शरीर दिख रहा है — अब शुरू करें। | உடல் முழுவதும் தெரிகிறது — தொடங்குங்கள். | శరీరం పూర్తిగా కనిపిస్తోంది — ప్రారంభించండి. | ಸಂಪೂರ್ಣ ದೇಹ ಕಾಣುತ್ತಿದೆ — ಪ್ರಾರಂಭಿಸಿ. |
| `PAIN_ROM_LIMIT` | Stop depth here — stay within your safe range. | यहीं रुकें — सुरक्षित सीमा से आगे न झुकें। | இங்கேயே நிறுத்துங்கள் — பாதுகாப்பான வரம்பில் இருங்கள். | ఇక్కడే ఆపండి — సురక్షిత పరిధిలోనే ఉండండి. | ಇಲ್ಲೇ ನಿಲ್ಲಿಸಿ — ಸುರಕ್ಷಿತ ಮಿತಿಯಲ್ಲಿರಿ. |
| `KNEE_VALGUS_LEFT` | Left knee caving inward — align knee over toes. | बायाँ घुटना अंदर जा रहा है — घुटने को पंजों की सीध में बाहर रखें। | இடது முழங்கால் உள்ளே சாய்கிறது — கால் விரல்களுக்கு நேராக வைக்கவும். | ఎడమ మోకాలు లోపలికి వంగుతోంది — కాలి వేళ్లకు నేరుగా ఉంచండి. | ಎಡ ಮೊಣಕಾಲು ಒಳಗೆ ಬಾಗುತ್ತಿದೆ — ಕಾಲ್ಬೆರಳುಗಳ ನೇರಕ್ಕೆ ಇಡಿ. |
| `KNEE_VALGUS_RIGHT` | Right knee caving inward — align knee over toes. | दायाँ घुटना अंदर जा रहा है — घुटने को पंजों की सीध में बाहर रखें। | வலது முழங்கால் உள்ளே சாய்கிறது — கால் விரல்களுக்கு நேராக வைக்கவும். | కుడి మోకాలు లోపలికి వంగుతోంది — కాలి వేళ్లకు నేరుగా ఉంచండి. | ಬಲ ಮೊಣಕಾಲು ಒಳಗೆ ಬಾಗುತ್ತಿದೆ — ಕಾಲ್ಬೆರಳುಗಳ ನೇರಕ್ಕೆ ಇಡಿ. |
| `TRAP_SHRUG` | Relax your shoulder down away from your ear. | कंधा ढीला छोड़ें — कान से नीचे रखें। | தோள்பட்டையைத் தளர்த்தி கீழே இறக்கவும். | భుజాన్ని వదులుగా ఉంచి కిందకు దించండి. | ಭುಜವನ್ನು ಸಡಿಲಗೊಳಿಸಿ ಕೆಳಗೆ ಇಡಿ. |
| `TRUNK_LEAN` | Keep your chest upright and back straight. | सीना सीधा रखें — आगे या बगल में न झुकें। | மார்பை நிமிர்த்தி முதுகை நேராக வைக்கவும். | ఛాతీని నిటారుగా ఉంచి వీపును నేరుగా ఉంచండి. | ಎದೆಯನ್ನು ನೇರವಾಗಿಟ್ಟು ಬೆನ್ನು ನೆಟ್ಟಗಿಡಿ. |
| `LUMBAR_ARCH` | Avoid over-arching your lower back. | कमर को ज़्यादा ऊपर न मोड़ें। | கீழ் முதுகை அதிகமாக வளைக்க வேண்டாம். | నడుమును ఎక్కువగా వంచకండి. | ಸೊಂಟವನ್ನು ಅತಿಯಾಗಿ ಬಾಗಿಸಬೇಡಿ. |
| `FAST_DROP` | Slow down smoothly — control the movement. | धीरे नीचे जाएँ — गति पर नियंत्रण रखें। | மெதுவாக இறங்குங்கள் — இயக்கத்தைக் கட்டுப்படுத்தவும். | నెమ్మదిగా కదలండి — వేగాన్ని నియంత్రించండి. | ನಿಧಾನವಾಗಿ ಮಾಡಿ — ಚಲನೆಯನ್ನು ನಿಯಂತ್ರಿಸಿ. |
| `GOOD_REP_RISE` | Very good — rise slowly. | बहुत बढ़िया — धीरे ऊपर आएँ। | மிக நன்று — மெதுவாக எழுங்கள். | చాలా బాగుంది — నెమ్మదిగా పైకి లేవండి. | ತುಂಬಾ ಚೆನ್ನಾಗಿದೆ — ನಿಧಾನವಾಗಿ ಮೇಲೆ ಬನ್ನಿ. |
| `OCCLUSION_PROMPT` | Clothing is covering a joint — turn slightly sideways. | कपड़े से जोड़ ढक रहा है — थोड़ा तिरछा घूमें। | உடை மூட்டை மறைக்கிறது — சற்று பக்கவாட்டில் திரும்பவும். | బట్టలు కీలును కప్పివేశాయి — కొద్దిగా పక్కకు తిరగండి. | ಬಟ್ಟೆಯಿಂದ ಕೀಲು ಮರೆಯಾಗಿದೆ — ಸ್ವಲ್ಪ ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿ. |
| `VOICE_ABORT_ACK` | Exercise stopped safely. Take a breath and rest. | अभ्यास सुरक्षित रूप से रोक दिया गया है। आराम करें। | பயிற்சி பாதுகாப்பாக நிறுத்தப்பட்டது. ஓய்வெடுங்கள். | వ్యాయామం సురక్షితంగా ఆపబడింది. విశ్రాంతి తీసుకోండి. | ವ್ಯಾಯಾಮವನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ನಿಲ್ಲಿಸಲಾಗಿದೆ. ವಿಶ್ರಾಂತಿ ಪಡೆಯಿರಿ. |

**Emergency Voice Abort Keywords (Case-Insensitive Substring Match)**:
`["stop", "halt", "pause", "रुको", "ruko", "बंद", "நிறுத்து", "ఆపండి", "ನಿಲ್ಲಿಸಿ"]`
