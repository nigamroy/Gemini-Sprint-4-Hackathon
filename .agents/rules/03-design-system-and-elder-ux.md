---
description: Human-crafted, elder-accessible visual design system, typography, cartoon exercise coach character rules, and anti-AI-slop enforcement for Flutter.
---

# Rule 03: Design System, Cartoon Exercise Coach & Elder-First UX

## 1. Visual Identity: "Warm Clinical Atelier"

PhysioMirror MUST feel like a calm, tactile, trustworthy modern physiotherapy clinic — inspired directly by the warm architectural clarity of the project deck and Japanese/Scandinavian rehabilitation ergonomics. It MUST NEVER look like a generic AI-generated dark-mode fitness app.

### Core Color Tokens (Locked — Do Not Invent Random Accent Colors)

| Role | Token Name | Hex | Usage |
| :--- | :--- | :--- | :--- |
| Primary Canvas | `pmPaper` | `#FAF9F5` | Main app background — warm off-white, zero glare for aging eyes |
| Secondary Surface | `pmStone` | `#F2EFE7` | Soft recessed panels, protocol chips, secondary containers |
| Elevated Card | `pmWhite` | `#FFFFFF` | Clean cards with `1px` hairline border `#E5E0D5` (no heavy drop shadows) |
| Primary Brand / Safe | `pmSpruce` | `#11644D` | Primary CTAs, safe ROM arc, clean rep badges, doctor trend line |
| Positive Wash | `pmSageWash` | `#E8F3EE` | Active audio cue banner, safe form callout, completed day check |
| Warning / Fault | `pmTerracotta` | `#C84B24` | Valgus warning, Safe ROM Ceiling alert, fast-drop correction |
| Alert Wash | `pmClayWash` | `#FBECE7` | Form Guard warning container, clinical safety callout |
| Primary Ink | `pmInk` | `#181817` | Headlines, body text, strong icons (WCAG AAA on `#FAF9F5`) |
| Muted Ink | `pmSlate` | `#5E5B54` | Supporting copy, timestamps, secondary metadata (WCAG AA+) |
| Floor HUD Contrast | `pmHudObsidian` | `#141A17` | ONLY for the high-contrast Rep Counter block read from 5–6 ft on the floor |
| Floor HUD Accent | `pmHudMint` | `#74E3B4` | High-luminance rep digits inside `pmHudObsidian` for 6-ft floor legibility |

---

## 2. Typography & Tabular Telemetry

Use **two intentional typefaces** via `google_fonts` (with graceful local fallback):
- **Primary UI & Headlines**: `Plus Jakarta Sans` — warm, open humanist apertures, ultra-legible for elders with mild presbyopia.
- **Clinical Telemetry & Numerals**: `IBM Plex Mono` — used strictly for joint angles (`92°`), IMU tilt (`+17.4°`), rep counters (`08/12`), and ROM deltas (`+12.1°`).
  - **MANDATORY**: Apply `FontFeature.tabularFigures()` to EVERY live number so digits never shake horizontally at 30–60 FPS.

### Type Scale (Elder-First Minimums)
- **Floor HUD Rep Count**: `76sp–92sp`, Bold, `IBM Plex Mono` (must be readable from 6 feet away).
- **Screen Headline**: `26sp–30sp`, SemiBold, tight tracking (`-0.5`), sentence case.
- **Section Title**: `19sp–21sp`, SemiBold.
- **Body Copy**: `16sp–17sp`, Regular, line-height `1.45` (NEVER smaller than `15sp` for patient-facing instructions).
- **Button Labels**: `17sp–18sp`, SemiBold, active plain verbs (`"Start exercise"`, `"Share with doctor"`, `"Stop now"`).

---

## 3. Elder-First Ergonomics & Accessibility

- **Touch Targets**: Minimum `56 × 56 dp` for all controls; primary patient CTAs MUST be `60–64 dp` tall, full-width or generous pill/rounded-rect (`14–16 dp` radius).
- **One Clear Job Per Screen**: Patient screens NEVER present dense multi-column menus or jargon. Max 1 primary CTA above the fold.
- **Eyes-Free Exercise Mode**: During an active workout, the patient MUST NOT have to read small text. Communicate depth via rising-pitch audio tone, form via instant regional voice cues, and status via giant color-coded rep counter + silhouette alignment.
- **Language Switcher**: Always accessible within 1 tap (`EN | हिं | தமி | తెలు | ಕನ್ನ`) using native script labels so elders recognize their language immediately.
- **Plain, Warm Copy**: Active voice, short sentences, zero technical jargon on patient screens (say `"Lean phone against a wall"` — not `"Initialize IMU quaternion"`). Keep technical telemetry clean and calm for the Calibration & Clinician views.

---

## 4. Bespoke Cartoon Exercise Coach Character (Signature UX Element)

The user explicitly requested friendly, easy-to-follow cartoon character illustrations showing how to perform each exercise alongside live camera tracking:
- **Consistent Character Identity**: One warm, approachable illustrated 2D rehab coach character ("Mira" or "Aarav", friendly everyday Indian wellness attire — clean spruce tunic/top and neutral track pants, warm flat-editorial vector illustration style matching `#FAF9F5` / `#11644D` / `#C84B24`, transparent or `#F2EFE7` studio backdrop).
- **All 6 Protocols Covered**: Dedicated, anatomically clear Start & Peak-Hold character visuals (plus smooth animated transition + target joint arc indicator) for every one of the 6 protocols:
  1. Mini / Box Squat
  2. Terminal Knee Extension
  3. Shoulder Abduction
  4. Glute Bridge
  5. Standing Hip Abduction
  6. Single-Leg Stance
- **Dual-Purpose Placement**:
  1. **Pre-Session Guide Card**: Character animates the exercise loop calmly with 3 plain steps + breathing/safety cue before the patient steps back.
  2. **Live Camera Tracking Companion**: During active live tracking, display a clean, non-cluttered **Character Target Reference Pip / Split Guide** paired with the live camera + color-coded 3D skeleton overlay (Spruce Green when aligned within safe zone, Terracotta highlight directly on the specific compensating joint like an inward knee!).

---

## 5. Strict Anti-AI-Slop Checklist (Reject UI That Breaks Any Item)

- NO neon purple/cyan/indigo AI gradients or glowing glassmorphism dark mode.
- NO tracked-out ALL-CAPS eyebrow labels stacked above every heading.
- NO identical cookie-cutter grid of 6 cards with matching drop shadows (`BoxShadow` blur spam). Prefer crisp `1px` warm borders (`#E5E0D5`) and intentional layout hierarchy (Hero "Today's Prescribed Plan" card + clear horizontal/vertical flow).
- NO unnecessary staggered bounce animations on every page load. Motion MUST answer user actions or communicate real-time joint progress (depth gauge, character exercise animation, clean rep pulse).
- NO placeholder copy ("Lorem ipsum", "Patient 123", "Exercise A"). Use authentic clinical rehab scenarios (e.g., *Post-ACL Week 4*, *Frozen Shoulder Phase 2*, realistic ROM trends).
- NO clipped overflow (`RenderFlex overflowed`) at standard mobile (`390×844`), tablet, or desktop web (`1280×800`) viewports.
