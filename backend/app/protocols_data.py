"""Locked 6 orthopedic protocols and 5-language voice cue matrix.

Strictly mirrors `docs/SPEC_LOCK.md` verbatim. Do not invent extra protocols
or alter protocol IDs, landmark indices, or clinical cue keys.
"""

from __future__ import annotations

from typing import Any

OCCLUSION_VISIBILITY_THRESHOLD = 0.65

SAFETY_DISCLAIMER_FULL = (
    "Adherence & form guidance aid for clinician-prescribed physiotherapy. "
    "Not a diagnostic or medical prescription device."
)

SAFETY_DISCLAIMER_ASSISTANT = (
    "Guidance aid only — contact your physiotherapist for medical advice or new pain."
)

EMERGENCY_ABORT_KEYWORDS: list[str] = [
    "stop",
    "halt",
    "pause",
    "रुको",
    "ruko",
    "बंद",
    "நிறுத்து",
    "ఆపండి",
    "ನಿಲ್ಲಿಸಿ",
]

CANONICAL_LANDMARKS: dict[int, str] = {
    11: "left_shoulder",
    12: "right_shoulder",
    13: "left_elbow",
    14: "right_elbow",
    15: "left_wrist",
    16: "right_wrist",
    23: "left_hip",
    24: "right_hip",
    25: "left_knee",
    26: "right_knee",
    27: "left_ankle",
    28: "right_ankle",
    31: "left_foot_index",
    32: "right_foot_index",
}

PROTOCOLS: list[dict[str, Any]] = [
    {
        "protocol_id": "mini_box_squat",
        "display_name": "Mini / Box Squat (45–90°)",
        "clinical_indication": "Post-ACL & Knee OA · Valgus & Depth Guard",
        "primary_angle_description": (
            "Knee flexion (0° = straight standing leg, 90° = thighs parallel; "
            "computed as 180° - angle(hip, knee, ankle) after 3D IMU deskew)."
        ),
        "required_landmarks": [11, 12, 23, 24, 25, 26, 27, 28, 31, 32],
        "target_rom_min_deg": 45.0,
        "target_rom_max_deg": 85.0,
        "default_safe_rom_ceiling_deg": 95.0,
        "iso_hold_duration_sec": 1.5,
        "default_target_reps": 12,
        "default_target_sets": 3,
        "fault_thresholds": {
            "PAIN_ROM_LIMIT": {
                "priority": 1,
                "metric": "knee_flexion_deg",
                "threshold": 95.0,
                "unit": "deg",
                "description": "Knee flexion > safe_rom_ceiling_deg",
            },
            "PRIMARY_ALIGNMENT": {
                "priority": 2,
                "metric": "knee_valgus_deg",
                "threshold": 8.0,
                "unit": "deg",
                "description": "Medial knee displacement inward from hip-ankle frontal plane > 8.0°",
            },
            "POSTURAL_COMPENSATION": {
                "priority": 3,
                "metric": "trunk_lean_deg",
                "threshold": 25.0,
                "unit": "deg",
                "description": "Torso forward lean from gravity vertical > 25.0°",
            },
            "FAST_DROP": {
                "priority": 4,
                "metric": "eccentric_velocity_deg_s",
                "threshold": 75.0,
                "unit": "deg/s",
                "description": "Eccentric flexion angular velocity > 75.0°/s",
            },
        },
        "patient_three_step_guide": [
            "Stand shoulder-width apart facing the propped phone, 5–6 feet back.",
            "Bend your knees slowly as if sitting toward a chair until you hear the chime.",
            "Hold steadily while keeping knees lined up over your toes, then rise smoothly.",
        ],
    },
    {
        "protocol_id": "terminal_knee_extension",
        "display_name": "Terminal Knee Extension",
        "clinical_indication": "Total Knee Replacement · Lockout & Hold",
        "primary_angle_description": (
            "Knee extension angle (180° = full straight lockout; measured via "
            "angle(hip, knee, ankle) in gravity-deskewed 3D space)."
        ),
        "required_landmarks": [23, 24, 25, 26, 27, 28],
        "target_rom_min_deg": 170.0,
        "target_rom_max_deg": 180.0,
        "default_safe_rom_ceiling_deg": 183.0,
        "iso_hold_duration_sec": 3.0,
        "default_target_reps": 15,
        "default_target_sets": 3,
        "fault_thresholds": {
            "PAIN_ROM_LIMIT": {
                "priority": 1,
                "metric": "knee_extension_deg",
                "threshold": 183.0,
                "unit": "deg",
                "description": "Knee angle > safe_rom_ceiling_deg (hyperextension guard)",
            },
            "PRIMARY_ALIGNMENT": {
                "priority": 2,
                "metric": "hold_oscillation_deg",
                "threshold": 6.0,
                "unit": "deg",
                "description": "Incomplete lockout bounce oscillating > 6.0° during ISO_HOLD",
            },
            "POSTURAL_COMPENSATION": {
                "priority": 3,
                "metric": "pelvis_torso_tilt_deg",
                "threshold": 12.0,
                "unit": "deg",
                "description": "Hip hitch / trunk sway > 12.0°",
            },
            "FAST_DROP": {
                "priority": 4,
                "metric": "return_flexion_velocity_deg_s",
                "threshold": 70.0,
                "unit": "deg/s",
                "description": "Return flexion velocity > 70.0°/s",
            },
        },
        "patient_three_step_guide": [
            "Sit or stand comfortably sideways so your full leg is clearly visible.",
            "Gently tighten your thigh muscle to straighten your knee smoothly.",
            "Hold straight for 3 slow seconds until the bell chimes, then relax slowly.",
        ],
    },
    {
        "protocol_id": "shoulder_abduction",
        "display_name": "Shoulder Abduction",
        "clinical_indication": "Frozen Shoulder · Trap Shrug & Lean Guard",
        "primary_angle_description": (
            "Glenohumeral abduction (0° = arm resting at side, 90° = horizontal; "
            "angle(hip, shoulder, elbow) in gravity-aligned frontal plane)."
        ),
        "required_landmarks": [11, 12, 13, 14, 15, 16, 23, 24],
        "target_rom_min_deg": 75.0,
        "target_rom_max_deg": 120.0,
        "default_safe_rom_ceiling_deg": 130.0,
        "iso_hold_duration_sec": 2.0,
        "default_target_reps": 10,
        "default_target_sets": 3,
        "fault_thresholds": {
            "PAIN_ROM_LIMIT": {
                "priority": 1,
                "metric": "shoulder_abduction_deg",
                "threshold": 130.0,
                "unit": "deg",
                "description": "Abduction angle > safe_rom_ceiling_deg",
            },
            "PRIMARY_ALIGNMENT": {
                "priority": 2,
                "metric": "trap_shrug_elevation_deg",
                "threshold": 10.0,
                "unit": "deg",
                "description": "Active shoulder elevation relative to contralateral shoulder line > 10.0°",
            },
            "POSTURAL_COMPENSATION": {
                "priority": 3,
                "metric": "lateral_trunk_lean_deg",
                "threshold": 12.0,
                "unit": "deg",
                "description": "Torso side-bend away from lifted arm > 12.0°",
            },
            "FAST_DROP": {
                "priority": 4,
                "metric": "arm_lowering_velocity_deg_s",
                "threshold": 80.0,
                "unit": "deg/s",
                "description": "Arm lowering speed > 80.0°/s",
            },
        },
        "patient_three_step_guide": [
            "Stand tall facing the phone with both arms relaxed at your sides.",
            "Raise your affected arm out to the side slowly with thumb pointing up.",
            "Keep your shoulders relaxed and down away from your ears, hold, and lower slowly.",
        ],
    },
    {
        "protocol_id": "glute_bridge",
        "display_name": "Glute Bridge",
        "clinical_indication": "Lower-Back Rehab · Lumbar Arch Guard",
        "primary_angle_description": (
            "Hip extension angle (angle(shoulder, hip, knee) in sagittal side view; "
            "neutral floor lie ~125°, full safe bridge ~170°–178°)."
        ),
        "required_landmarks": [11, 12, 23, 24, 25, 26, 27, 28],
        "target_rom_min_deg": 165.0,
        "target_rom_max_deg": 178.0,
        "default_safe_rom_ceiling_deg": 185.0,
        "iso_hold_duration_sec": 3.0,
        "default_target_reps": 12,
        "default_target_sets": 3,
        "fault_thresholds": {
            "PAIN_ROM_LIMIT": {
                "priority": 1,
                "metric": "hip_extension_deg",
                "threshold": 185.0,
                "unit": "deg",
                "description": "Hip angle > safe_rom_ceiling_deg (lumbar over-arch)",
            },
            "PRIMARY_ALIGNMENT": {
                "priority": 2,
                "metric": "pelvic_sag_asymmetry_deg",
                "threshold": 8.0,
                "unit": "deg",
                "description": "Left/right hip vertical drop difference > 8.0°",
            },
            "POSTURAL_COMPENSATION": {
                "priority": 3,
                "metric": "lumbar_arch_deg",
                "threshold": 10.0,
                "unit": "deg",
                "description": "Mid-back flare beyond shoulder-hip-knee straight line > 10.0°",
            },
            "FAST_DROP": {
                "priority": 4,
                "metric": "hip_lowering_velocity_deg_s",
                "threshold": 65.0,
                "unit": "deg/s",
                "description": "Hip lowering speed > 65.0°/s",
            },
        },
        "patient_three_step_guide": [
            "Lie on a mat sideways to the phone with knees bent and feet flat on the floor.",
            "Press through your heels to lift your hips into one straight line from shoulders to knees.",
            "Avoid over-arching your lower back; hold for 3 seconds and lower gently.",
        ],
    },
    {
        "protocol_id": "standing_hip_abduction",
        "display_name": "Standing Hip Abduction",
        "clinical_indication": "Hip Recovery · Lateral Torso Lean Guard",
        "primary_angle_description": (
            "Hip abduction away from vertical plumb line (0° = standing neutral, "
            "30°–40° = target side lift; computed from gravity vertical and hip->ankle vector)."
        ),
        "required_landmarks": [11, 12, 23, 24, 25, 26, 27, 28],
        "target_rom_min_deg": 25.0,
        "target_rom_max_deg": 40.0,
        "default_safe_rom_ceiling_deg": 48.0,
        "iso_hold_duration_sec": 2.0,
        "default_target_reps": 12,
        "default_target_sets": 2,
        "fault_thresholds": {
            "PAIN_ROM_LIMIT": {
                "priority": 1,
                "metric": "hip_abduction_deg",
                "threshold": 48.0,
                "unit": "deg",
                "description": "Abduction angle > safe_rom_ceiling_deg",
            },
            "PRIMARY_ALIGNMENT": {
                "priority": 2,
                "metric": "pelvic_hike_deg",
                "threshold": 9.0,
                "unit": "deg",
                "description": "Contralateral hip drop/hike > 9.0°",
            },
            "POSTURAL_COMPENSATION": {
                "priority": 3,
                "metric": "lateral_torso_lean_deg",
                "threshold": 12.0,
                "unit": "deg",
                "description": "Upper body leaning sideways > 12.0°",
            },
            "FAST_DROP": {
                "priority": 4,
                "metric": "leg_return_velocity_deg_s",
                "threshold": 75.0,
                "unit": "deg/s",
                "description": "Leg return velocity > 75.0°/s",
            },
        },
        "patient_three_step_guide": [
            "Stand facing the phone; keep a sturdy chair beside you for light fingertip balance.",
            "Lift your straight leg smoothly out to the side without tilting your upper body.",
            "Hold briefly at the chime, then bring your leg back slowly with control.",
        ],
    },
    {
        "protocol_id": "single_leg_stance",
        "display_name": "Single-Leg Stance",
        "clinical_indication": "Ankle Sprain & Elderly Fall Prevention",
        "primary_angle_description": (
            "Balance stability hold duration (ISO_HOLD timer) while non-stance ankle "
            "is elevated above stance ankle (delta_y > 0.08 m) and torso sway stays < 8°."
        ),
        "required_landmarks": [11, 12, 23, 24, 25, 26, 27, 28],
        "target_rom_min_deg": 0.0,
        "target_rom_max_deg": 8.0,
        "default_safe_rom_ceiling_deg": 18.0,
        "iso_hold_duration_sec": 10.0,
        "default_target_reps": 5,
        "default_target_sets": 2,
        "fault_thresholds": {
            "PAIN_ROM_LIMIT": {
                "priority": 1,
                "metric": "lateral_torso_sway_deg",
                "threshold": 18.0,
                "unit": "deg",
                "description": "Fall sway guard: lateral torso sway > safe_rom_ceiling_deg (18°)",
            },
            "PRIMARY_ALIGNMENT": {
                "priority": 2,
                "metric": "trendelenburg_pelvic_drop_deg",
                "threshold": 10.0,
                "unit": "deg",
                "description": "Trendelenburg hip line tilt > 10.0°",
            },
            "POSTURAL_COMPENSATION": {
                "priority": 3,
                "metric": "trunk_lean_deg",
                "threshold": 12.0,
                "unit": "deg",
                "description": "Torso lean > 12.0°",
            },
            "FAST_DROP": {
                "priority": 4,
                "metric": "early_foot_touchdown_sec",
                "threshold": 10.0,
                "unit": "sec",
                "description": "Early foot touchdown before 10.0 s hold completes",
            },
        },
        "patient_three_step_guide": [
            "Stand facing the phone next to a stable chair or kitchen counter.",
            "Gently lift one foot a few inches off the floor and fix your eyes straight ahead.",
            "Hold calmly until the bell chimes; touch the chair anytime if you feel unsteady.",
        ],
    },
]

PROTOCOLS_BY_ID: dict[str, dict[str, Any]] = {p["protocol_id"]: p for p in PROTOCOLS}

VOICE_CUE_MATRIX: dict[str, dict[str, str]] = {
    "CALIBRATED_READY": {
        "en": "Full body framed. You may begin.",
        "hi": "पूरा शरीर दिख रहा है — अब शुरू करें।",
        "ta": "உடல் முழுவதும் தெரிகிறது — தொடங்குங்கள்.",
        "te": "శరీరం పూర్తిగా కనిపిస్తోంది — ప్రారంభించండి.",
        "kn": "ಸಂಪೂರ್ಣ ದೇಹ ಕಾಣುತ್ತಿದೆ — ಪ್ರಾರಂಭಿಸಿ.",
    },
    "PAIN_ROM_LIMIT": {
        "en": "Stop depth here — stay within your safe range.",
        "hi": "यहीं रुकें — सुरक्षित सीमा से आगे न झुकें।",
        "ta": "இங்கேயே நிறுத்துங்கள் — பாதுகாப்பான வரம்பில் இருங்கள்.",
        "te": "ఇక్కడే ఆపండి — సురక్షిత పరిధిలోనే ఉండండి.",
        "kn": "ಇಲ್ಲೇ ನಿಲ್ಲಿಸಿ — ಸುರಕ್ಷಿತ ಮಿತಿಯಲ್ಲಿರಿ.",
    },
    "KNEE_VALGUS_LEFT": {
        "en": "Left knee caving inward — align knee over toes.",
        "hi": "बायाँ घुटना अंदर जा रहा है — घुटने को पंजों की सीध में बाहर रखें।",
        "ta": "இடது முழங்கால் உள்ளே சாய்கிறது — கால் விரல்களுக்கு நேராக வைக்கவும்.",
        "te": "ఎడమ మోకాలు లోపలికి వంగుతోంది — కాలి వేళ్లకు నేరుగా ఉంచండి.",
        "kn": "ಎಡ ಮೊಣಕಾಲು ಒಳಗೆ ಬಾಗುತ್ತಿದೆ — ಕಾಲ್ಬೆರಳುಗಳ ನೇರಕ್ಕೆ ಇಡಿ.",
    },
    "KNEE_VALGUS_RIGHT": {
        "en": "Right knee caving inward — align knee over toes.",
        "hi": "दायाँ घुटना अंदर जा रहा है — घुटने को पंजों की सीध में बाहर रखें।",
        "ta": "வலது முழங்கால் உள்ளே சாய்கிறது — கால் விரல்களுக்கு நேராக வைக்கவும்.",
        "te": "కుడి మోకాలు లోపలికి వంగుతోంది — కాలి వేళ్లకు నేరుగా ఉంచండి.",
        "kn": "ಬಲ ಮೊಣಕಾಲು ಒಳಗೆ ಬಾಗುತ್ತಿದೆ — ಕಾಲ್ಬೆರಳುಗಳ ನೇರಕ್ಕೆ ಇಡಿ.",
    },
    "TRAP_SHRUG": {
        "en": "Relax your shoulder down away from your ear.",
        "hi": "कंधा ढीला छोड़ें — कान से नीचे रखें।",
        "ta": "தோள்பட்டையைத் தளர்த்தி கீழே இறக்கவும்.",
        "te": "భుజాన్ని వదులుగా ఉంచి కిందకు దించండి.",
        "kn": "ಭುಜವನ್ನು ಸಡಿಲಗೊಳಿಸಿ ಕೆಳಗೆ ಇಡಿ.",
    },
    "TRUNK_LEAN": {
        "en": "Keep your chest upright and back straight.",
        "hi": "सीना सीधा रखें — आगे या बगल में न झुकें।",
        "ta": "மார்பை நிமிர்த்தி முதுகை நேராக வைக்கவும்.",
        "te": "ఛాతీని నిటారుగా ఉంచి వీపును నేరుగా ఉంచండి.",
        "kn": "ಎದೆಯನ್ನು ನೇರವಾಗಿಟ್ಟು ಬೆನ್ನು ನೆಟ್ಟಗಿಡಿ.",
    },
    "LUMBAR_ARCH": {
        "en": "Avoid over-arching your lower back.",
        "hi": "कमर को ज़्यादा ऊपर न मोड़ें।",
        "ta": "கீழ் முதுகை அதிகமாக வளைக்க வேண்டாம்.",
        "te": "నడుమును ఎక్కువగా వంచకండి.",
        "kn": "ಸೊಂಟವನ್ನು ಅತಿಯಾಗಿ ಬಾಗಿಸಬೇಡಿ.",
    },
    "FAST_DROP": {
        "en": "Slow down smoothly — control the movement.",
        "hi": "धीरे नीचे जाएँ — गति पर नियंत्रण रखें।",
        "ta": "மெதுவாக இறங்குங்கள் — இயக்கத்தைக் கட்டுப்படுத்தவும்.",
        "te": "నెమ్మదిగా కదలండి — వేగాన్ని నియంత్రించండి.",
        "kn": "ನಿಧಾನವಾಗಿ ಮಾಡಿ — ಚಲನೆಯನ್ನು ನಿಯಂತ್ರಿಸಿ.",
    },
    "GOOD_REP_RISE": {
        "en": "Very good — rise slowly.",
        "hi": "बहुत बढ़िया — धीरे ऊपर आएँ।",
        "ta": "மிக நன்று — மெதுவாக எழுங்கள்.",
        "te": "చాలా బాగుంది — నెమ్మదిగా పైకి లేవండి.",
        "kn": "ತುಂಬಾ ಚೆನ್ನಾಗಿದೆ — ನಿಧಾನವಾಗಿ ಮೇಲೆ ಬನ್ನಿ.",
    },
    "OCCLUSION_PROMPT": {
        "en": "Clothing is covering a joint — turn slightly sideways.",
        "hi": "कपड़े से जोड़ ढक रहा है — थोड़ा तिरछा घूमें।",
        "ta": "உடை மூட்டை மறைக்கிறது — சற்று பக்கவாட்டில் திரும்பவும்.",
        "te": "బట్టలు కీలును కప్పివేశాయి — కొద్దిగా పక్కకు తిరగండి.",
        "kn": "ಬಟ್ಟೆಯಿಂದ ಕೀಲು ಮರೆಯಾಗಿದೆ — ಸ್ವಲ್ಪ ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿ.",
    },
    "VOICE_ABORT_ACK": {
        "en": "Exercise stopped safely. Take a breath and rest.",
        "hi": "अभ्यास सुरक्षित रूप से रोक दिया गया है। आराम करें।",
        "ta": "பயிற்சி பாதுகாப்பாக நிறுத்தப்பட்டது. ஓய்வெடுங்கள்.",
        "te": "వ్యాయామం సురక్షితంగా ఆపబడింది. విశ్రాంతి తీసుకోండి.",
        "kn": "ವ್ಯಾಯಾಮವನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ನಿಲ್ಲಿಸಲಾಗಿದೆ. ವಿಶ್ರಾಂತಿ ಪಡೆಯಿರಿ.",
    },
}
