<div align="center">

# PhysioMirror

### Offline-First 3D Home Physiotherapy Coach · Zero-Video Privacy · Elder-First Clinical UX

*Built for the **Gemini Sprint 4 Hackathon***

[![Flutter](https://img.shields.io/badge/Flutter-3.x%20Web%20%7C%20iOS%20%7C%20Android-02569B?logo=flutter&logoColor=white)](app/)
[![FastAPI](https://img.shields.io/badge/FastAPI-Python%203.11+-009688?logo=fastapi&logoColor=white)](backend/)
[![MediaPipe](https://img.shields.io/badge/MediaPipe-Pose%20Landmarker%20Full%203D-11644D)](app/web/mediapipe_bridge.js)
[![Privacy](https://img.shields.io/badge/Privacy-100%25%20Zero--Video%20RAM--Only-11644D)](.agents/rules/02-privacy-and-zero-video.md)
[![Languages](https://img.shields.io/badge/Voice%20%26%20UI-EN%20%7C%20हिं%20%7C%20தமி%20%7C%20తెలు%20%7C%20ಕನ್ನ-C84B24)](app/lib/core/i18n/)
[![Tests](https://img.shields.io/badge/Automated%20Tests-48%2F48%20Passing-11644D)](#9-verification--automated-test-matrix)
[![Pitch Deck](https://img.shields.io/badge/Pitch%20Deck-9%20Slides%20Inline-C84B24)](#pitch-deck-presentation)

**Prop your phone on the bedroom floor. Follow Coach Mira in your mother tongue. Send your doctor a `≤12 KB` WhatsApp report — with zero video ever recorded or uploaded.**

[Pitch Deck Presentation](#pitch-deck-presentation) · [Why PhysioMirror](#1-the-problem--core-intuition) · [System Architecture](#2-system-architecture) · [How It Works](#3-how-physiomirror-works) · [Mathematical Foundations](#4-mathematical-foundations--biomechanics-engine) · [6 Clinical Protocols](#5-the-6-locked-orthopedic-protocols) · [Voice & Privacy](#6-calm-5-language-voice-coaching--zero-video-privacy) · [Quickstart](#10-evaluator-quickstart-2-minutes)

</div>

---

## Pitch Deck Presentation

<div align="center">

### Slide 01 / 09 — PhysioMirror: Floor-Propped Offline Home Physiotherapy Coach
<img src="docs/slides/slide-1.png" width="100%" alt="Slide 1: PhysioMirror Overview & Floor-Propped Gravity Calibration" />

<br/>

### Slide 02 / 09 — The Problem: Why Home Physiotherapy Fails
<img src="docs/slides/slide-2.png" width="100%" alt="Slide 2: Why Home Physiotherapy Fails" />

<br/>

### Slide 03 / 09 — Landscape Comparison: Built for Everyday Indian Households
<img src="docs/slides/slide-3.png" width="100%" alt="Slide 3: Landscape Comparison" />

<br/>

### Slide 04 / 09 — How PhysioMirror Works in Three Simple Steps
<img src="docs/slides/slide-4.png" width="100%" alt="Slide 4: Patient Experience Flow" />

<br/>

### Slide 05 / 09 — Three Technical Breakthroughs (IMU 3D Deskew, Deterministic FSM, Loose-Clothing Guard)
<img src="docs/slides/slide-5.png" width="100%" alt="Slide 5: Core Technical Innovation" />

<br/>

### Slide 06 / 09 — Inside the Product: Patient Floor HUD & 12 KB WhatsApp Doctor Card
<img src="docs/slides/slide-6.png" width="100%" alt="Slide 6: Patient UX & Clinician Output" />

<br/>

### Slide 07 / 09 — Google On-Device AI & System Architecture
<img src="docs/slides/slide-7.png" width="100%" alt="Slide 7: Google Technology Architecture" />

<br/>

### Slide 08 / 09 — Clinical Scope, Safety Guardrails & India-Scale Impact
<img src="docs/slides/slide-8.png" width="100%" alt="Slide 8: 6 Clinical Protocols, Safety & Impact" />

<br/>

### Slide 09 / 09 — Engineering Progress & Sprint Verification Roadmap
<img src="docs/slides/slide-9.png" width="100%" alt="Slide 9: Engineering Progress & Roadmap" />

</div>

---

## 1. The Problem & Core Intuition

Over **65% of orthopedic rehabilitation patients** (post-ACL reconstruction, Total Knee Replacement, Frozen Shoulder, lumbar back pain, hip recovery, and elderly fall prevention) drop off or perform exercises with harmful compensations once they leave the physiotherapy clinic.

Existing fitness or AI-coach apps fail real recovering patients—especially **elderly users in Indian households**—for five deeply practical engineering reasons. **PhysioMirror was engineered from first principles to solve every single one:**

| Real-World Failure Mode | Why Generic Apps Break | PhysioMirror's Engineered Solution |
| :--- | :--- | :--- |
| **No Tripod at Home** | Patients lean their phone on the floor against a wall or water bottle (`0°–20°` pitch tilt). Naive 2D pixel angles suffer up to **`±18°` perspective error**, miscounting reps or missing dangerous depth. | **Gyro-Calibrated 3D Gravity Deskew** ($R_x(-\theta) R_z(-\phi)$) recovers true 3D joint angles within **`< 0.5°`** across `0°–20°` floor pitch. |
| **Loose Home Attire** | Kurtas, salwars, dupattas, and sarees frequently occlude knees or hips, causing generic CV trackers to shout false error alarms. | **Loose-Clothing Occlusion Guard** (`visibility < 0.65`) immediately pauses fault scoring and speaks one calm `30°` diagonal stance prompt—never nagging. |
| **Bedroom Privacy & Dignity** | Patients refuse to record or upload home exercise videos to cloud servers. | **100% Zero-Video RAM-Only Vision**: video frames live solely in volatile RAM for `<16 ms` and are destroyed immediately. FastAPI actively blocks media (`415`) and payloads `>32 KB` (`413`). |
| **LLM Hallucination Risk** | Asking an LLM to count reps or judge joint angles introduces latency, non-determinism, and clinical safety risk. | **Strict Deterministic Separation**: 100% of joint math, FSM state transitions, rep counts, and safety guards run in pure deterministic Dart on-device. LLMs are strictly prohibited from real-time kinematics. |
| **Clinician Handoff Friction** | Doctors don't have time to log into yet another patient portal or download 50 MB videos over weak clinic Wi-Fi. | **1-Tap `≤12 KB` WhatsApp Doctor Card** (actual size `~6.9 KB` vector SVG) containing 7-day ROM progression, clean vs. compensated reps, valgus/lean faults, Pain VAS delta, and a structured clinical note. |

---

## Meet Coach Mira — Bespoke 2D Illustrated Rehab Guide

Elderly patients shouldn't have to decipher cryptic stick figures or dark neon dashboards. PhysioMirror pairs real-time 3D biomechanical tracking with **Coach Mira**—a warm, consistent 2D illustrated character performing smooth 60 FPS rehabilitation animations across all 6 orthopedic protocols:

<div align="center">

| Standing Hip Abduction *(Default)* | Mini / Box Squat | Terminal Knee Extension |
| :---: | :---: | :---: |
| <img src="app/assets/characters/standing_hip_abduction.png" width="160" alt="Standing Hip Abduction" /> | <img src="app/assets/characters/mini_box_squat.png" width="160" alt="Mini Box Squat" /> | <img src="app/assets/characters/terminal_knee_extension.png" width="160" alt="Terminal Knee Extension" /> |
| **Shoulder Abduction** | **Glute Bridge** | **Single-Leg Stance** |
| <img src="app/assets/characters/shoulder_abduction.png" width="160" alt="Shoulder Abduction" /> | <img src="app/assets/characters/glute_bridge.png" width="160" alt="Glute Bridge" /> | <img src="app/assets/characters/single_leg_stance.png" width="160" alt="Single-Leg Stance" /> |

</div>

---

## 2. System Architecture

PhysioMirror strictly separates **hard real-time deterministic on-device biomechanics** (100% offline-capable, zero network calls during exercise) from **optional post-session structured telemetry sync**:

```mermaid
flowchart TB
    subgraph ONDEVICE["ON-DEVICE REAL-TIME LOOP — 100% OFFLINE · ZERO VIDEO SAVED"]
        direction TB
        CAM["Smartphone Camera / Webcam<br/>Volatile RAM Frame (&lt;16 ms TTL)"] --> MP["MediaPipe Pose Landmarker FULL (float16)<br/>33 3D World Landmarks · minConf 0.60"]
        IMU["6-Axis IMU / Floor Tilt Calibration<br/>Pitch θ (0°–20°) · Roll φ"] --> DESKEW
        MP --> VIS{"Visibility Guard<br/>All required ≥ 0.65?"}
        VIS -- "No (Loose Clothing / Out of Frame)" --> PAUSE["Pause Fault Scoring<br/>Speak Once Per Episode"]
        VIS -- "Yes" --> DESKEW["3D Gravity Deskew<br/>p_world = R_x(-θ) · R_z(-φ) · p_cam"]
        DESKEW --> FILTER["Meter-Calibrated 3D 1-Euro Filter<br/>x,y (4.5 Hz) · Monocular z (2.2 Hz)"]
        DESKEW -. "0-Frame Unfiltered Safety Tap" .-> PRIO
        FILTER --> EVAL["Protocol Evaluator (6 Locked Protocols)<br/>Cross-Product atan2 · Pelvic Valgus · Signed Abduction"]
        EVAL --> FSM["Strict 5-State Clinical FSM<br/>IDLE → READY → ECCENTRIC → ISO_HOLD → CONCENTRIC"]
        FSM --> PRIO["Clinical Priority Queue<br/>1. Pain ROM &gt; 2. Alignment &gt; 3. Posture &gt; 4. Fast Drop"]
        PRIO --> HUD["Elder-First Patient HUD &amp; Guided Studio<br/>76–92 sp Floor Numerals · 60 FPS Coach Mira · ROM Gauge"]
        PRIO --> AUDIO["Calm Anti-Nagging Voice Coach + Depth Chime<br/>5 Indian Languages · 440–660 Hz Rising Pitch"]
    end

    subgraph HANDOFF["POST-SESSION HANDOFF — VALIDATED JSON ONLY (≤12 KB)"]
        direction LR
        SUMMARY["SessionTelemetrySummary JSON<br/>Strict extra='forbid' · Zero Media"] --> FIREWALL["FastAPI Zero-Video Privacy Firewall<br/>Rejects media (415) &amp; &gt;32 KB (413)"]
        FIREWALL --> DB[("SQLite Local Default<br/>Neon Postgres Ready")]
        DB --> SVG["≤12 KB WhatsApp Doctor Card<br/>~6.9 KB Crisp Vector SVG"]
        DB --> PHYS["Physician Report Console<br/>7-Day ROM Trend · Live Safe ROM Ceiling"]
        DB --> GENAI["Optional Post-Session Summary &amp; Ask Mira AI<br/>Gemini (google-genai) / Offline 5-Lang Fallback"]
    end

    FSM -- "Session Complete / Abort" --> SUMMARY
```

---

## 3. How PhysioMirror Works

1. **Exercise-Motion Splash & Today's Prescribed Plan**
   - Opens with an animated exercise-motion splash screen ([physio_splash_screen.dart](app/lib/features/splash/physio_splash_screen.dart)) displaying 60 FPS Coach Mira inside a synchronized kinematic `3D ROM` sweep ring, transitioning cleanly into **Sunita Sharma's** personalized daily plan featuring **Standing Hip Abduction** as the default hero protocol alongside all 6 prescribed exercises.
   - Instant 1-tap **Language Dropdown** in the Top App Bar translates 100% of UI labels, exercise steps, phase cues, and Coach Mira's voice between **English, हिन्दी, தமிழ், తెలుగు, and ಕನ್ನಡ**.

2. **10-Second Zero-Tripod Floor Calibration**
   - Guides the patient to lean their phone against a bedroom wall or water bottle at 5–6 ft clearance (`0°–20°` tilt), locking the gravity pitch angle $\theta$ and roll angle $\phi$ into the 3D deskew pipeline.

3. **Dual-Mode Tracking: Guided Rehab Studio & Live 3D Webcam**
   - **Guided Rehab Studio** ([guided_demo_stage.dart](app/lib/features/session/guided_demo_stage.dart)): Split-view teaching studio pairing large 60 FPS animated Coach Mira + live phase-highlighted **Step 1 → Step 2 → Step 3** instructions on the left with the live 33-joint IMU-deskewed skeleton mirror + vertical **Target ROM & Safe Limit (`MAX`) gauge** on the right.
   - **Live 3D Camera Mode** ([mediapipe_bridge.js](app/web/mediapipe_bridge.js)): Runs MediaPipe `pose_landmarker_full` in-browser purely in volatile RAM with color-coded joint overlays (Clinical Spruce `#11644D` when safe, Terracotta `#C84B24` on the exact compensating joint), rising-pitch depth chime (`440–660 Hz`), and `<150 ms` single-word voice abort (`"Stop"` / `"रुको"`) + 64 dp on-screen **STOP NOW** button.

4. **1-Tap `≤12 KB` WhatsApp Doctor Card & Physician Safe ROM Console**
   - Immediately after a set (or safety halt), captures Pain VAS (`0–10`) and renders a crisp **~6.9 KB SVG Doctor Card** ready to share over WhatsApp, while the **Physician Console** lets the clinician inspect 7-day ROM gains, compensation breakdown, and adjust each protocol's **Safe ROM Ceiling** live (updating the patient's Priority 1 safety guard in real time).

---

## 4. Mathematical Foundations & Biomechanics Engine

Every angle, velocity, alignment check, and rep count in PhysioMirror is computed deterministically in pure Dart ([app/lib/biomechanics/](app/lib/biomechanics/)). Zero LLM inference touches real-time joint kinematics.

### 4.1 Gyro-Calibrated 3D Coordinate Gravity Deskew

**Intuition**: When a smartphone leans back on the floor at pitch $\theta \in [0^\circ, 20^\circ]$ and lateral roll $\phi$, camera-space coordinates tilt backward relative to true gravity. Measuring a squat or torso lean directly in 2D image space produces up to `±18°` false error.

We transform every 3D world landmark vector $\mathbf{p}_{\text{cam}} = [x, y, z]^\top$ from MediaPipe into gravity-aligned world coordinates $\mathbf{p}_{\text{world}}$ via exact rigid-body inverse Euler rotation ([imu_deskew.dart](app/lib/biomechanics/imu_deskew.dart)):

$$\mathbf{p}_{\text{world}} = \mathbf{R}_x(-\theta)\,\mathbf{R}_z(-\phi)\,\mathbf{p}_{\text{cam}}$$

where:

$$\mathbf{R}_z(-\phi) = \begin{bmatrix} \cos(-\phi) & -\sin(-\phi) & 0 \\ \sin(-\phi) & \cos(-\phi) & 0 \\ 0 & 0 & 1 \end{bmatrix}, \qquad \mathbf{R}_x(-\theta) = \begin{bmatrix} 1 & 0 & 0 \\ 0 & \cos(-\theta) & -\sin(-\theta) \\ 0 & \sin(-\theta) & \cos(-\theta) \end{bmatrix}$$

> **Verified Accuracy**: Unit tests across $\theta \in \{0^\circ, 5^\circ, 10^\circ, 15^\circ, 18^\circ, 20^\circ\}$ with $\phi = 2.5^\circ$ confirm **`< 0.5°` absolute error** on both 3D knee flexion and gravity-vertical trunk lean—whereas naive 2D angles diverge by **`> 10°–18°`** at $\theta = 18^\circ$.

---

### 4.2 Singularity-Free Cross-Product `atan2` Joint Angle

**Intuition**: The textbook dot-product formula $\arccos\!\left(\frac{\vec{u}\cdot\vec{v}}{\|\vec{u}\|\|\vec{v}\|}\right)$ suffers catastrophic floating-point precision loss near $0^\circ$ and $180^\circ$ because $\frac{d}{dx}\arccos(x) \to -\infty$ as $x \to \pm 1$. In orthopedic rehab, **`170°–183°` full extension** is the *exact* clinical zone for **Terminal Knee Extension** and **Glute Bridge**!

Given joint triple $(\mathbf{A}, \mathbf{B}, \mathbf{C})$ with limb vectors $\vec{u} = \mathbf{A} - \mathbf{B}$ and $\vec{v} = \mathbf{C} - \mathbf{B}$, PhysioMirror computes the interior angle via the cross-product `atan2` formulation ([imu_deskew.dart](app/lib/biomechanics/imu_deskew.dart)):

$$\theta_{\text{joint}} = \operatorname{atan2}\!\left(\|\vec{u} \times \vec{v}\|,\; \vec{u} \cdot \vec{v}\right) \cdot \frac{180^\circ}{\pi} \;\in\; [0^\circ, 180^\circ]$$

> **Verified Accuracy**: Tested at $179.5^\circ$ full knee extension with **`< 0.01°` numerical error**.

---

### 4.3 Meter-Calibrated Pre-Angle 3D 1-Euro Adaptive Low-Pass Filter

**Intuition**: Monocular pose models exhibit 2–3× higher jitter along depth ($z$) than in the image plane ($x, y$). Because angles and lateral valgus are **non-linear** functions of $(x, y, z)$, filtering *only* the final scalar angle suffers positive noise bias (Jensen's inequality). Conversely, over-filtering creates lag during rapid movements (`Fast Drop`).

We apply an adaptive **1-Euro Low-Pass Filter** (Casiez et al., CHI 2012) to **each 3D world landmark coordinate** *before* geometric projection ([one_euro_filter.dart](app/lib/biomechanics/one_euro_filter.dart), [clinical_fsm.dart](app/lib/biomechanics/clinical_fsm.dart)):

$$\tau(f_c) = \frac{1}{2\pi f_c}, \qquad \alpha(f_c, \Delta t) = \frac{1}{1 + \frac{\tau(f_c)}{\Delta t}}$$

$$\hat{\dot{x}}_t = \alpha(f_{c,d}, \Delta t)\,\frac{x_t - \hat{x}_{t-1}}{\Delta t} + \bigl(1 - \alpha(f_{c,d}, \Delta t)\bigr)\,\hat{\dot{x}}_{t-1}$$

$$f_c(t) = f_{c,\min} + \beta\,|\hat{\dot{x}}_t|, \qquad \hat{x}_t = \alpha(f_c(t), \Delta t)\,x_t + \bigl(1 - \alpha(f_c(t), \Delta t)\bigr)\,\hat{x}_{t-1}$$

**Unit-Calibrated Parameters** (because limb speeds in meters/sec `~0.3–1.5 m/s` are `~100×` smaller numerically than degrees/sec `~30–150°/s`):

| Signal Stage | $f_{c,\min}$ (Hz) | $\beta$ (Speed Slope) | $f_{c,d}$ (Hz) | Engineering Role |
| :--- | :---: | :---: | :---: | :--- |
| **3D Image-Plane $(x, y)$** | `4.5` | `3.0` | `2.5` | Smooths camera micro-tremor while tracking slow supine/standing ramps with `<0.5°` phase lag |
| **3D Monocular Depth $(z)$** | `2.2` | `2.0` | `1.5` | Suppresses >70% of monocular Z-depth jitter *before* 3D cross-product & valgus projection |
| **HUD Display Scalars** | `1.0` | `0.007` | `1.0` | Rock-steady `76–92 sp` floor numerals during `ISO_HOLD` |
| **Priority 1 Safety Tap** | *Unfiltered* | — | — | Parallel raw deskew check triggers `PAIN_ROM_LIMIT` with **0-frame filter lag** |

---

### 4.4 Stance-Invariant 3D Knee Valgus & Signed Outward Hip Abduction

**Intuition**: When an elder turns `30°` diagonally to prevent loose-clothing occlusion, measuring knee collapse or hip abduction strictly along the camera's raw X-axis fails completely.

Instead, PhysioMirror constructs the patient's anatomical **pelvic lateral unit axis** $\hat{\mathbf{u}}$ directly in the gravity-horizontal $XZ$ plane from `left_hip` ($\mathbf{H}_L$) to `right_hip` ($\mathbf{H}_R$):

$$\hat{\mathbf{u}} = \frac{\bigl[H_{R,x} - H_{L,x},\; 0,\; H_{R,z} - H_{L,z}\bigr]^\top}{\sqrt{(H_{R,x} - H_{L,x})^2 + (H_{R,z} - H_{L,z})^2}}$$

- **Medial Knee Valgus** (Mini / Box Squat, [imu_deskew.dart](app/lib/biomechanics/imu_deskew.dart)):
  Let $\hat{\mathbf{u}}_{\text{med}} = +\hat{\mathbf{u}}$ for the left leg and $-\hat{\mathbf{u}}$ for the right leg. Projecting femur $(\mathbf{K} - \mathbf{H})$ and hip-ankle $(\mathbf{A} - \mathbf{H})$ onto $\hat{\mathbf{u}}_{\text{med}}$:

  $$\alpha_{\text{femur}} = \operatorname{atan2}\!\bigl((\mathbf{K}-\mathbf{H})\cdot\hat{\mathbf{u}}_{\text{med}},\; |K_y - H_y|\bigr), \qquad \alpha_{\text{tibia}} = \operatorname{atan2}\!\bigl((\mathbf{A}-\mathbf{K})\cdot\hat{\mathbf{u}}_{\text{med}},\; |A_y - K_y|\bigr)$$

  $$\theta_{\text{valgus}} = \max\!\left(0^\circ,\; (\alpha_{\text{femur}} - \alpha_{\text{tibia}})\cdot\frac{180^\circ}{\pi}\right)$$

  *Intuition*: Returns `0°` when aligned or tracking outward (varus/neutral), and positive degrees exclusively when the knee collapses medially inward—completely invariant to `30°` diagonal stance.

- **Signed Outward Standing Hip Abduction** ([protocol_evaluator.dart](app/lib/biomechanics/protocol_evaluator.dart)):

  $$d_{\text{out},L} = \max\!\bigl(0,\; -(\mathbf{A}_L - \mathbf{H}_L)\cdot\hat{\mathbf{u}}\bigr), \qquad d_{\text{out},R} = \max\!\bigl(0,\; +(\mathbf{A}_R - \mathbf{H}_R)\cdot\hat{\mathbf{u}}\bigr)$$

  $$\theta_{\text{abd}} = \max\!\left(\operatorname{atan2}\!\bigl(d_{\text{out},L},\; |A_{L,y} - H_{L,y}|\bigr),\; \operatorname{atan2}\!\bigl(d_{\text{out},R},\; |A_{R,y} - H_{R,y}|\bigr)\right)\cdot\frac{180^\circ}{\pi}$$

  *Intuition*: Clamping to outward projection strictly rejects accidental inward leg crossing (**adduction = `0°`**) so false crossover steps can never register as a clean rep.

- **Signed Hyperextension Detection (TKE & Glute Bridge)**:
  Because `atan2` returns interior angles in $[0^\circ, 180^\circ]$, PhysioMirror checks the signed vertical chord residual of the middle joint against the endpoint line segment; if the knee dips inferiorly (seated TKE) or the hip flares superiorly above the shoulder–knee line (Glute Bridge), the angle unwraps cleanly to $360^\circ - \theta > 180^\circ$ so Priority 1 protects against hyperextension and lumbar over-arching.

- **Spike-Resistant Velocity & 180 ms Elder Micro-Wobble Grace**:
  - Eccentric angular velocity uses a **3-sample median filter** over consecutive frames so isolated 1-frame camera spikes never trigger false `Fast Drop` warnings while genuine rapid drops still alert in `<50 ms`.
  - During `ISO_HOLD`, a **`180 ms` micro-wobble grace window** prevents a momentary elder tremor or single noisy frame from wiping out an almost-completed hold, while sustained exits (`> 180 ms`) cleanly reset to `ECCENTRIC`.

---

### 4.5 Strict 5-State Deterministic Clinical FSM & Priority Queue

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> READY : Full body framed (vis ≥ 0.65)<br/>& neutral start posture
    READY --> ECCENTRIC : Movement past start threshold
    ECCENTRIC --> ISO_HOLD : Target therapeutic ROM reached
    ECCENTRIC --> READY : Partial rep abandoned
    ISO_HOLD --> CONCENTRIC : Hold ≥ holdDurationSec<br/>(180 ms elder micro-wobble grace)
    ISO_HOLD --> ECCENTRIC : Left target band &gt; 180 ms
    ISO_HOLD --> READY : Early balance foot touchdown
    CONCENTRIC --> READY : Returned to neutral<br/>(+1 cleanRep or +1 compensatedRep)

    IDLE --> ABORTED : Voice "Stop"/"रुको" or STOP button
    READY --> ABORTED : Voice "Stop"/"रुको" or Safe Ceiling +3° (0.6s)
    ECCENTRIC --> ABORTED : Voice "Stop"/"रुको" or Safe Ceiling +3° (0.6s)
    ISO_HOLD --> ABORTED : Voice "Stop"/"रुको" or Safe Ceiling +3° (0.6s)
    CONCENTRIC --> ABORTED : Voice "Stop"/"रुको" or Safe Ceiling +3° (0.6s)
    ABORTED --> IDLE : Explicit patient reset
```

When multiple compensations occur in the same frame, the **Clinical Priority Queue** suppresses all lower-priority alerts and emits strictly the single highest-priority clinical cue:

```mermaid
flowchart LR
    P1["Priority 1 (Highest)<br/>PAIN_ROM_LIMIT<br/>Exceeds Clinician Safe Ceiling<br/>0-frame tap · Urgent Interrupt"] --> P2["Priority 2<br/>PRIMARY_ALIGNMENT<br/>Valgus &gt; 8° · Trap Shrug &gt; 10°<br/>Pelvic Drop / TKE Bounce"]
    P2 --> P3["Priority 3<br/>POSTURAL_COMPENSATION<br/>Trunk Lean · Lumbar Arch"]
    P3 --> P4["Priority 4 (Lowest)<br/>FAST_DROP / TEMPO<br/>Velocity &gt; 65–80°/s · Early Touchdown"]
```

---

## 5. The 6 Locked Orthopedic Protocols

All 6 clinical protocols are contract-locked verbatim in [docs/SPEC_LOCK.md](docs/SPEC_LOCK.md) and shared across Dart and FastAPI:

| # | Protocol ID | Clinical Indication | Primary Metric | Target ROM Band | Default Safe Ceiling | ISO Hold | Prescription | Primary / Postural Fault Guard |
| :-: | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **1** | `standing_hip_abduction` *(Default)* | Hip Recovery | Signed outward hip abduction | `25° – 40°` | `48°` | `2.0 s` | `12 × 2` | Pelvic hike `> 9°` · Lateral lean `> 12°` |
| **2** | `mini_box_squat` | Post-ACL & Knee OA | 3D knee flexion (`180° - θ`) | `45° – 85°` | `95°` | `1.5 s` | `12 × 3` | Knee valgus `> 8°` · Trunk lean `> 25°` |
| **3** | `terminal_knee_extension` | Total Knee Replacement | Signed knee lockout (`θ`) | `170° – 180°` | `183°` | `3.0 s` | `15 × 3` | Lockout bounce `> 6°` · Trunk sway `> 12°` |
| **4** | `shoulder_abduction` | Frozen Shoulder | Glenohumeral abduction | `75° – 120°` | `130°` | `2.0 s` | `10 × 3` | Trap shrug `> 10°` · Side lean `> 12°` |
| **5** | `glute_bridge` | Lower-Back Rehab | Signed hip extension | `165° – 178°` | `185°` | `3.0 s` | `12 × 3` | Pelvic sag `> 8°` · Lumbar arch `> 10°` |
| **6** | `single_leg_stance` | Ankle Sprain & Fall Prevention | Balance hold + torso sway | Sway `< 8°` | `18°` sway | `10.0 s` | `5 × 2` | Pelvic drop `> 10°` · Early touchdown |

---

## 6. Calm 5-Language Voice Coaching & Zero-Video Privacy

### Anti-Nagging Natural Voice Coaching ([voice_cue_cadence.dart](app/lib/audio/voice_cue_cadence.dart))
Patients hate robotic, nagging apps that repeat warnings every few seconds or clip themselves mid-sentence. PhysioMirror solves this with a dedicated deterministic speech cadence policy:
- **Neural Regional Indian Female Voices**: Plays studio-grade RAM-cached `edge-tts` voices via `/api/v1/tts/speak` (`en-IN-NeerjaNeural`, `hi-IN-SwaraNeural`, `ta-IN-PallaviNeural`, `te-IN-ShrutiNeural`, `kn-IN-SapnaNeural`) with seamless offline browser `SpeechSynthesis` fallback in Airplane Mode.
- **Episode-Based Occlusion Silence**: Waits `600 ms` of continuous occlusion (ignoring brief movement flickers), speaks `OCCLUSION_PROMPT` **at most once per occlusion episode**, and stays completely quiet on audio until the user achieves clean framing for `≥ 3.0 s` (and `≥ 20 s` elapsed).
- **Smart Form-Fault Backoff & Zero Clipping**: Non-urgent form alerts never interrupt an active sentence (`isSpeaking` guard), back off to `9.0 s`, and cap at 2 reminders per continuous fault streak—while **Priority 1 (`PAIN_ROM_LIMIT`)** and **Emergency Abort** still interrupt immediately (`<120 ms`).
- **Warm Milestone Feedback + Rising-Pitch Depth Chime**: Celebrates first clean rep, halfway progress, and set completion in all 5 languages alongside a pure Web Audio API `440 → 660 Hz` eyes-free depth chime.

### 100% Zero-Video Privacy Firewall ([backend/app/main.py](backend/app/main.py))
- Camera frames never leave volatile browser/mobile RAM (`<16 ms` lifetime). Zero `MediaRecorder`, zero disk writes, zero base64 frames.
- FastAPI middleware rejects any `image/*`, `video/*`, `multipart/form-data`, or `application/octet-stream` request with **`HTTP 415 Unsupported Media Type`** and rejects any JSON telemetry body exceeding `32 KB` with **`HTTP 413 Content Too Large`**.
- Pydantic schemas enforce `extra="forbid"` so undocumented or raw landmark arrays can never sneak into storage or optional Gemini prompts.

---

## 7. Backend REST API Reference

| Method | Endpoint | Purpose & Privacy Guarantee |
| :---: | :--- | :--- |
| `GET` | `/health` | Health status, active DB dialect (`sqlite` / `postgresql`), zero-video firewall check |
| `GET` | `/api/v1/protocols` | Returns all 6 locked clinical protocols verbatim |
| `POST` | `/api/v1/sessions` | Persists validated `SessionTelemetrySummary` (`≤12 KB`, `extra="forbid"`, zero media) |
| `GET` | `/api/v1/patients/{id}/progress` | 7-day adherence, peak ROM trend, valgus/fault breakdown, Pain VAS delta, prescriptions |
| `GET` | `/api/v1/patients/{id}/doctor-card.svg` | Generates crisp **`≤12 KB` (~6.9 KB)** WhatsApp-ready vector SVG Doctor Card |
| `PATCH` | `/api/v1/patients/{id}/prescriptions/{protocol_id}` | Physician live update of `safe_rom_ceiling_deg`, target ROM band, hold duration & reps |
| `POST` | `/api/v1/reports/summary` | Generates 5-language structured clinician progress note (Gemini `google-genai` or offline deterministic template) |
| `POST` | `/api/v1/assistant/chat` | **Ask Mira AI** non-diagnostic care guide with instant sharp-pain red-flag escalation |
| `GET` | `/api/v1/tts/speak` | RAM-LRU-cached neural regional Indian female TTS audio (`audio/mpeg`) for natural voice coaching |

---

## 8. Tech Stack & Design System

- **Frontend**: Flutter `3.x` (Web, Android, iOS), Riverpod state management, `CustomPainter` 60 FPS articulated Coach Mira & 33-joint 3D skeleton, Web Audio API depth chime, `MediaPipe Tasks Vision` (`pose_landmarker_full.task` float16).
- **Design Language — "Warm Clinical Atelier"**: Warm Porcelain canvas (`#FAF9F5`), Clinical Spruce (`#11644D`), Terracotta safety alerts (`#C84B24`), `Plus Jakarta Sans` + `IBM Plex Mono` (`FontFeature.tabularFigures()`), `56–64 dp` elder touch targets, `76–92 sp` floor-readable HUD numerals—zero dark-mode AI slop.
- **Backend**: Python `3.11+`, FastAPI, SQLAlchemy 2.0 Async, SQLite local default (zero-config hackathon setup) with drop-in Neon Lakebase Postgres support via `DATABASE_URL`, `edge-tts`, and optional `google-genai` (`>= 3.8.0`).

---

## 9. Verification & Automated Test Matrix

All **48 automated tests** pass cleanly across both backend and frontend:

| Suite | Location | Tests | Verified Guarantees |
| :--- | :--- | :---: | :--- |
| **3D Biomechanics & Clinical FSM** | [biomechanics_engine_test.dart](app/test/biomechanics/biomechanics_engine_test.dart) | **19 / 19** | `<0.5°` IMU deskew across `0°–20°` pitch, `<0.01°` `atan2` accuracy at `179.5°`, signed hip abduction adduction rejection, 1-Euro jitter suppression, 180 ms micro-wobble grace, full 5-state FSM lifecycle across all 6 protocols, Priority Queue collision resolution, `<0.65` occlusion pause, `<150 ms` emergency abort |
| **Voice Cadence, Splash & Responsive UI** | [widget_smoke_test.dart](app/test/widget_smoke_test.dart) | **6 / 6** | Anti-nagging occlusion/fault cadence policy, natural speech smoothing, 60 FPS Coach Mira across all 6 protocols, Exercise-Motion Splash Screen + full 6-screen interactive flows verified with **zero `RenderFlex` overflows** on Desktop (`1280×800`) & Mobile (`390×844`) |
| **FastAPI Privacy, Schema & Doctor Card** | [test_api.py](backend/tests/test_api.py) | **23 / 23** | All 6 protocol routes, strict `extra="forbid"`, `HTTP 415` media blocking, `HTTP 413` `>32 KB` blocking, `≤12 KB` SVG Doctor Card (`6,936 B`), live Safe ROM Ceiling override, 5-language summary & Ask Mira AI red-flag safety |
| **Static Analysis & JS Bridge** | `flutter analyze` & `node --check` | **0 errors** | Clean Dart static analysis and valid ES module syntax on [mediapipe_bridge.js](app/web/mediapipe_bridge.js) |

---

## 10. Evaluator Quickstart (2 Minutes)

### Prerequisites
- Python `3.11+` with [`uv`](https://docs.astral.sh/uv/)
- Flutter SDK `3.24+` (Chrome for Web)

### Step 1 — Start the FastAPI Backend (`http://127.0.0.1:8000`)

```bash
cd backend
uv sync
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000
```

> Runs out of the box with local SQLite (`physiomirror.db`) and offline 5-language clinical templates. Optional: copy `backend/.env.example` → `backend/.env` to enable `GEMINI_API_KEY` or Neon `DATABASE_URL`.

### Step 2 — Run the Flutter Web App (`http://127.0.0.1:8088`)

```bash
cd app
flutter pub get
flutter build web --release --no-wasm-dry-run
python3 -m http.server 8088 --bind 127.0.0.1 --directory build/web
```

Open **`http://127.0.0.1:8088`** in Chrome (or run `flutter run -d chrome` for hot reload).

### Step 3 — Run All 48 Automated Tests

```bash
# Backend (23/23 tests)
cd backend && uv run pytest

# Frontend (25/25 tests)
cd app && flutter test
```

---

## 11. Repository Structure

```text
├── README.md                          # Architecture, mathematics, intuition & quickstart
├── AGENTS.md                          # Master AI governance & anti-hallucination constitution
├── .agents/rules/                     # Clinical safety, zero-video privacy, elder UX & stack rules
├── docs/
│   ├── slides/                        # 9-slide visual Pitch Deck embedded inline in README.md
│   └── SPEC_LOCK.md                   # Single-source-of-truth clinical contracts & 5-lang matrix
├── app/
│   ├── assets/characters/             # 7 bespoke 2D Coach Mira illustrations (all 6 protocols)
│   ├── lib/
│   │   ├── audio/                     # Neural TTS, offline fallback, anti-nagging cadence, depth chime
│   │   ├── biomechanics/              # IMU 3D deskew, 1-Euro filter, 6-protocol evaluator, 5-state FSM
│   │   ├── core/                      # Theme, 5-language AppStrings & cues, Riverpod state, Coach Mira
│   │   ├── features/
│   │   │   ├── splash/                # Animated exercise-motion splash screen
│   │   │   ├── home/                  # Patient Today planning screen (Standing Hip Abduction default)
│   │   │   ├── calibration/           # 10s zero-tripod floor IMU calibration
│   │   │   ├── session/               # Guided Rehab Studio + Live 3D Webcam HUD + SkeletonPainter
│   │   │   ├── summary/               # Pain VAS check-in + 1-tap ≤12 KB WhatsApp Doctor Card
│   │   │   ├── clinician/             # Physician 7-day trend & live Safe ROM Ceiling console
│   │   │   └── assistant/             # Ask Mira AI non-diagnostic care chatbot
│   │   └── pose/                      # RAM-only MediaPipe Web bridge + 30 FPS demo generator
│   ├── web/                           # pose_landmarker_full JS bridge + pre-boot HTML splash
│   └── test/                          # 25 automated biomechanics, voice cadence & responsive UI tests
└── backend/
    ├── app/                           # FastAPI zero-video middleware, REST routes, SVG card, neural TTS
    └── tests/                         # 23 pytest API & privacy firewall tests
```

---

## Clinical Safety Disclaimer

PhysioMirror is an adherence and form-guidance aid for **clinician-prescribed** home physiotherapy routines. It never diagnoses medical conditions, never prescribes new exercises, and never overrides a physician's **Safe ROM Ceiling**.
