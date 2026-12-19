"""Clinical language summary & Mira Care Assistant service.

Strictly obeys PhysioMirror governance:
- Zero LLM biomechanics: NEVER computes angles, counts reps, or inspects images/video.
- Uses `google-genai` (`>= 3.8.0`) with `gemini-helium` (`store=False`) ONLY when
  `GEMINI_API_KEY` is configured, passing strictly structured telemetry JSON.
- Automatically and seamlessly degrades to warm, accurate 5-language
  (`en`, `hi`, `ta`, `te`, `kn`) deterministic templates when offline or unconfigured.
- Deterministic red-flag pain & diagnosis escalation ALWAYS runs before any LLM call.
"""

from __future__ import annotations

import asyncio
import json
import logging
import re
from typing import Any

from app.config import GEMINI_MODEL_ID, get_settings
from app.protocols_data import (
    PROTOCOLS_BY_ID,
    SAFETY_DISCLAIMER_ASSISTANT,
    SAFETY_DISCLAIMER_FULL,
)
from app.schemas import (
    AssistantChatRequest,
    AssistantChatResponse,
    ClinicalSummaryResponse,
    LanguageCode,
    PatientProgressResponse,
)

logger = logging.getLogger(__name__)

_LANGUAGE_NAMES: dict[str, str] = {
    "en": "English",
    "hi": "Hindi (Devanagari script)",
    "ta": "Tamil (Tamil script)",
    "te": "Telugu (Telugu script)",
    "kn": "Kannada (Kannada script)",
}

# Deterministic red-flag patterns (pain escalation, emergency symptoms, diagnosis/prescription requests)
_RED_FLAG_PATTERNS: list[str] = [
    # English severe/worsening pain & emergency symptoms
    r"\bsharp\s+pain\b",
    r"\bsevere\s+pain\b",
    r"\bsudden\s+pain\b",
    r"\bworsening\s+pain\b",
    r"\bpain\s+(is\s+)?getting\s+worse\b",
    r"\bpain\s+(got\s+)?worse\b",
    r"\bshooting\s+pain\b",
    r"\bstabbing\s+pain\b",
    r"\bunbearable\b",
    r"\bhurts?\s+(a\s+lot|badly|terribly|severely)\b",
    r"\bpain\s*(is\s*|level\s*|score\s*|vas\s*)?([789]|10)\b",
    r"\bswell(ing|ed)?\b",
    r"\bswollen\b",
    r"\bdizz(y|iness)\b",
    r"\bfaint(ing|ed)?\b",
    r"\blightheaded\b",
    r"\bnumb(ness)?\b",
    r"\btingling\b",
    r"\bchest\s+pain\b",
    r"\bshort(ness)?\s+of\s+breath\b",
    r"\bbreathless\b",
    r"\bknee\s+(buckled|gave\s+way|giving\s+way|locked|popped)\b",
    r"\bpop(ping)?\s+sound\b",
    r"\bgiving\s+way\b",
    # Diagnosis / medical prescription boundary
    r"\bdiagnos(e|is|ing)\b",
    r"\bdo\s+i\s+have\b",
    r"\bis\s+my\s+(acl|meniscus|ligament|tendon|rotator|knee|shoulder)\s+(torn|broken|fractured|damaged)\b",
    r"\bwhat\s+(disease|condition|injury)\s+do\s+i\s+have\b",
    r"\bprescribe\b",
    r"\bwhat\s+medicine\b",
    r"\bpainkiller\b",
    r"\bincrease\s+my\s+(safe\s+rom|ceiling|reps)\b",
    r"\braise\s+my\s+(safe\s+rom|ceiling)\b",
    # Hindi red flags
    r"तेज़\s*दर्द|तेज\s*दर्द|बहुत\s*दर्द|दर्द\s*बढ़|सूजन|चक्कर|सुन्न|सीने\s*में\s*दर्द|दवा\s*बता|बीमारी\s*बता|डायग्नोस",
    # Tamil red flags
    r"கடுமையான\s*வலி|வலி\s*அதிகம்|வீக்கம்|தலைசுற்றல்|மரத்து|நெஞ்சு\s*வலி|நோய்\s*கண்டறி",
    # Telugu red flags
    r"తీవ్రమైన\s*నొప్పి|నొప్పి\s*పెరుగు|వాపు|తలతిరగ|మొద్దుబార|ఛాతీ\s*నొప్పి",
    # Kannada red flags
    r"ತೀವ್ರ\s*ನೋವು|ನೋವು\s*ಹೆಚ್ಚ|ಊತ|ತಿರುಗುವಿಕೆ|ಮರಗಟ್ಟು|ಎದೆ\s*ನೋವು",
]

_COMPILED_RED_FLAGS = [re.compile(pat, re.IGNORECASE) for pat in _RED_FLAG_PATTERNS]


def detect_safety_red_flag(message: str) -> bool:
    """Return True if the message mentions pain red flags, emergency symptoms, or diagnosis requests."""
    text = (message or "").strip()
    if not text:
        return False
    return any(pattern.search(text) for pattern in _COMPILED_RED_FLAGS)


def _format_signed_delta(val: float) -> str:
    sign = "+" if val >= 0 else ""
    return f"{sign}{val:.1f}°"


def build_deterministic_clinician_note(progress: PatientProgressResponse) -> str:
    """Generate a crisp, structured English clinician note (<= 260 chars)."""
    clean_pct = round(progress.clean_rep_rate_pct)
    valgus_int = round(progress.valgus_rate_pct)
    prev_valgus_int = round(progress.valgus_rate_previous_pct)
    delta_str = _format_signed_delta(progress.peak_rom_delta_deg)
    return (
        f"{progress.rehab_phase_label}: {clean_pct}% clean reps "
        f"({progress.clean_reps}/{progress.total_reps}), adherence {progress.adherence_label}. "
        f"Peak ROM {progress.peak_rom_deg:.1f}° ({delta_str} vs baseline); "
        f"alignment fault rate {valgus_int}% (from {prev_valgus_int}%). "
        f"L/R sym {progress.lr_asymmetry_deg:.1f}°; Pain VAS {progress.pain_vas_start} -> {progress.pain_vas_current}."
    )


def build_deterministic_patient_encouragement(
    progress: PatientProgressResponse,
    language_code: LanguageCode,
) -> str:
    """Warm, elder-friendly, non-diagnostic progress encouragement in all 5 languages."""
    days = progress.adherence_days
    clean = progress.clean_reps
    peak = progress.peak_rom_deg
    pain_start = progress.pain_vas_start
    pain_now = progress.pain_vas_current

    if language_code == "hi":
        return (
            f"बहुत बढ़िया प्रगति, {progress.display_name}! इस सप्ताह आपने 7 में से {days} दिन अभ्यास किया "
            f"और {clean} साफ़ रेप्स पूरे किए। आपका अधिकतम घुटना मोड़ {peak:.1f}° तक पहुँचा "
            f"और दर्द {pain_start} से घटकर {pain_now} रह गया है। इसी तरह धीरे और सुरक्षित अभ्यास जारी रखें।"
        )
    if language_code == "ta":
        return (
            f"மிகச் சிறந்த முன்னேற்றம், {progress.display_name}! இந்த வாரம் 7 நாளில் {days} நாட்கள் பயிற்சி செய்து "
            f"{clean} சுத்தமான முறைகளை முடித்துள்ளீர்கள். உங்கள் முழங்கால் வளைவு {peak:.1f}° ஆக உயர்ந்துள்ளது, "
            f"வலி {pain_start} இலிருந்து {pain_now} ஆகக் குறைந்துள்ளது. பாதுகாப்பாகத் தொடருங்கள்."
        )
    if language_code == "te":
        return (
            f"అద్భుతమైన పురోగతి, {progress.display_name}! ఈ వారం మీరు 7 రోజుల్లో {days} రోజులు వ్యాయామం చేసి "
            f"{clean} స్పష్టమైన రెప్స్ పూర్తి చేశారు. మీ కీలు వంపు {peak:.1f}° కి చేరింది మరియు "
            f"నొప్పి {pain_start} నుండి {pain_now} కు తగ్గింది. ఇలాగే నెమ్మదిగా, సురక్షితంగా కొనసాగించండి."
        )
    if language_code == "kn":
        return (
            f"ತುಂಬಾ ಉತ್ತಮ ಪ್ರಗತಿ, {progress.display_name}! ಈ ವಾರ ನೀವು 7 ದಿನಗಳಲ್ಲಿ {days} ದಿನ ವ್ಯಾಯಾಮ ಮಾಡಿ "
            f"{clean} ಶುದ್ಧ ರೆಪ್‌ಗಳನ್ನು ಪೂರ್ಣಗೊಳಿಸಿದ್ದೀರಿ. ನಿಮ್ಮ ಗರಿಷ್ಠ ಚಲನೆ {peak:.1f}° ತಲುಪಿದ್ದು, "
            f"ನೋವು {pain_start} ರಿಂದ {pain_now} ಕ್ಕೆ ಇಳಿದಿದೆ. ಹೀಗೆಯೇ ನಿಧಾನವಾಗಿ ಮತ್ತು ಸುರಕ್ಷಿತವಾಗಿ ಮುಂದುವರಿಸಿ."
        )
    return (
        f"Wonderful consistency, {progress.display_name}! You completed {days} of 7 days this week "
        f"with {clean} clean, controlled reps. Your peak movement reached {peak:.1f}° while comfort "
        f"improved (Pain VAS {pain_start} -> {pain_now}). Keep moving slowly within your prescribed safe range."
    )


def _strip_json_fences(raw_text: str) -> str:
    cleaned = raw_text.strip()
    if cleaned.startswith("```"):
        cleaned = re.sub(r"^```(?:json)?\s*", "", cleaned)
        cleaned = re.sub(r"\s*```$", "", cleaned)
    return cleaned.strip()


def _call_gemini_interaction_sync(
    api_key: str,
    system_instruction: str,
    prompt_text: str,
    expect_json: bool = False,
) -> str | None:
    """Execute a synchronous `google-genai` Interactions API call using `gemini-helium`.

    Always sets `store=False` so patient telemetry is not retained server-side.
    """
    from google import genai

    client = genai.Client(api_key=api_key)
    kwargs: dict[str, Any] = {
        "model": GEMINI_MODEL_ID,
        "input": prompt_text,
        "system_instruction": system_instruction,
        "store": False,
        "timeout": 12.0,
    }
    if expect_json:
        kwargs["response_mime_type"] = "application/json"

    interaction = client.interactions.create(**kwargs)
    return interaction.output_text


async def generate_clinical_summary(
    progress: PatientProgressResponse,
    language_code: LanguageCode,
    protocol_id: str | None = None,
) -> ClinicalSummaryResponse:
    """Generate warm multilingual patient encouragement + concise clinician note.

    Passes ONLY structured numeric telemetry JSON to `gemini-helium` when
    `GEMINI_API_KEY` is configured; falls back seamlessly to deterministic
    5-language templates offline or on any API error.
    """
    fallback_encouragement = build_deterministic_patient_encouragement(
        progress=progress,
        language_code=language_code,
    )
    fallback_clinician_note = build_deterministic_clinician_note(progress)

    settings = get_settings()
    api_key = (settings.gemini_api_key or "").strip()
    if not api_key:
        return ClinicalSummaryResponse(
            patient_id=progress.patient_id,
            language_code=language_code,
            source="deterministic-offline-fallback",
            patient_encouragement=fallback_encouragement,
            clinician_note=fallback_clinician_note,
            safety_disclaimer=SAFETY_DISCLAIMER_FULL,
        )

    structured_payload = {
        "patient_alias": progress.display_name,
        "rehab_phase_label": progress.rehab_phase_label,
        "protocol_focus": protocol_id or progress.primary_protocol_id,
        "adherence_label": progress.adherence_label,
        "clean_reps": progress.clean_reps,
        "compensated_reps": progress.compensated_reps,
        "clean_rep_rate_pct": progress.clean_rep_rate_pct,
        "peak_rom_deg": progress.peak_rom_deg,
        "peak_rom_delta_deg": progress.peak_rom_delta_deg,
        "valgus_rate_pct": progress.valgus_rate_pct,
        "valgus_rate_previous_pct": progress.valgus_rate_previous_pct,
        "lr_asymmetry_deg": progress.lr_asymmetry_deg,
        "pain_vas_start": progress.pain_vas_start,
        "pain_vas_current": progress.pain_vas_current,
        "fault_breakdown": progress.fault_breakdown.model_dump(),
    }

    target_language = _LANGUAGE_NAMES[language_code]
    system_instruction = (
        "You are a warm, calm physiotherapy progress summarizer for PhysioMirror. "
        "STRICT CLINICAL SAFETY RULES: "
        "1. NEVER diagnose conditions, NEVER prescribe exercises, NEVER recommend increasing Safe ROM Ceiling, "
        "and NEVER recalculate or alter the provided numbers. "
        "2. Return strictly valid JSON with exactly two string keys: "
        "`patient_encouragement` (2 warm, plain, elder-friendly sentences in the requested language) and "
        "`clinician_note` (concise English clinical handoff note <= 240 characters referencing the exact metrics). "
        "3. Use ONLY the provided JSON metrics."
    )
    prompt_text = (
        f"Target language for patient_encouragement: {target_language} (code: {language_code}).\n"
        f"Structured telemetry JSON:\n{json.dumps(structured_payload, ensure_ascii=False)}"
    )

    try:
        raw_output = await asyncio.to_thread(
            _call_gemini_interaction_sync,
            api_key,
            system_instruction,
            prompt_text,
            True,
        )
        if raw_output:
            parsed = json.loads(_strip_json_fences(raw_output))
            encouragement = str(parsed.get("patient_encouragement", "")).strip()
            clinician_note = str(parsed.get("clinician_note", "")).strip()
            if encouragement and clinician_note:
                return ClinicalSummaryResponse(
                    patient_id=progress.patient_id,
                    language_code=language_code,
                    source="gemini-helium",
                    patient_encouragement=encouragement[:450],
                    clinician_note=clinician_note[:280],
                    safety_disclaimer=SAFETY_DISCLAIMER_FULL,
                )
    except Exception as exc:  # pragma: no cover - network failure path
        logger.warning("Gemini summary fallback triggered: %s", exc)

    return ClinicalSummaryResponse(
        patient_id=progress.patient_id,
        language_code=language_code,
        source="deterministic-offline-fallback",
        patient_encouragement=fallback_encouragement,
        clinician_note=fallback_clinician_note,
        safety_disclaimer=SAFETY_DISCLAIMER_FULL,
    )


# ---------------------------------------------------------------------------
# Mira Care Assistant (`POST /api/v1/assistant/chat`)
# ---------------------------------------------------------------------------

_SUGGESTED_PROMPTS: dict[str, list[str]] = {
    "en": [
        "How far should I stand from the phone?",
        "Why did it pause for loose clothes?",
        "How do I stop during pain?",
        "How do I send my report on WhatsApp?",
    ],
    "hi": [
        "मुझे फ़ोन से कितनी दूर खड़ा होना चाहिए?",
        "ढीले कपड़ों में ऐप क्यों रुक गया?",
        "दर्द होने पर तुरंत कैसे रोकूँ?",
        "व्हाट्सएप पर डॉक्टर कार्ड कैसे भेजूँ?",
    ],
    "ta": [
        "தொலைபேசியிலிருந்து எவ்வளவு தூரம் நிற்க வேண்டும்?",
        "தளர்வான உடையால் ஏன் இடைநிறுத்தம் ஆனது?",
        "வலி வந்தால் உடனே எப்படி நிறுத்துவது?",
        "வாட்ஸ்அப்பில் மருத்துவர் அறிக்கையை எப்படி அனுப்புவது?",
    ],
    "te": [
        "ఫోన్ నుండి నేను ఎంత దూరంలో నిలబడాలి?",
        "వదులుగా ఉన్న బట్టల వల్ల ఎందుకు ఆగింది?",
        "నొప్పి వస్తే వెంటనే ఎలా ఆపాలి?",
        "వాట్సాప్‌లో డాక్టర్ కార్డ్ ఎలా పంపాలి?",
    ],
    "kn": [
        "ಫೋನ್‌ನಿಂದ ನಾನು ಎಷ್ಟು ದೂರ ನಿಲ್ಲಬೇಕು?",
        "ಸಡಿಲವಾದ ಬಟ್ಟೆಯಿಂದ ಯಾಕೆ ವಿರಾಮವಾಯಿತು?",
        "ನೋವಾದರೆ ತಕ್ಷಣ ಹೇಗೆ ನಿಲ್ಲಿಸುವುದು?",
        "ವಾಟ್ಸಾಪ್‌ನಲ್ಲಿ ಡಾಕ್ಟರ್ ಕಾರ್ಡ್ ಹೇಗೆ ಕಳುಹಿಸುವುದು?",
    ],
}

_SAFETY_ESCALATION_REPLIES: dict[str, str] = {
    "en": (
        "Please stop exercising right away and rest in a comfortable position. "
        "PhysioMirror cannot diagnose symptoms, prescribe medication, or change your safe range. "
        "Because you mentioned significant pain, warning symptoms, or asked for medical advice, "
        "please contact your physiotherapist (Dr. Meera Nair, PT) or doctor before resuming. "
        "If you have chest pain, dizziness, sudden numbness, or severe swelling, seek urgent medical care immediately."
    ),
    "hi": (
        "कृपया अभी अभ्यास तुरंत रोक दें और आराम से बैठ जाएँ। "
        "PhysioMirror किसी बीमारी का निदान नहीं करता, दवा नहीं बताता और न ही सुरक्षित सीमा बदलता है। "
        "कृपया दोबारा अभ्यास शुरू करने से पहले अपनी फ़िज़ियोथेरेपिस्ट (Dr. Meera Nair, PT) या डॉक्टर से संपर्क करें। "
        "यदि सीने में दर्द, चक्कर, सुन्नपन या अचानक तेज़ सूजन हो, तो तुरंत आपातकालीन चिकित्सा सहायता लें।"
    ),
    "ta": (
        "தயவுசெய்து உடனடியாக பயிற்சியை நிறுத்திவிட்டு அமைதியாக ஓய்வெடுங்கள். "
        "PhysioMirror நோயைக் கண்டறியவோ, மருந்து பரிந்துரைக்கவோ, பாதுகாப்பான வரம்பை மாற்றவோ செய்யாது. "
        "தொடர்வதற்கு முன் உங்கள் பிசியோதெரபிஸ்ட் (Dr. Meera Nair, PT) அல்லது மருத்துவரைத் தொடர்பு கொள்ளவும். "
        "நெஞ்சு வலி, தலைசுற்றல், மரத்துப்போதல் அல்லது கடுமையான வீக்கம் இருந்தால் உடனடியாக மருத்துவ உதவி பெறுங்கள்."
    ),
    "te": (
        "దయచేసి వెంటనే వ్యాయామం ఆపి సౌకర్యవంతంగా విశ్రాంతి తీసుకోండి. "
        "PhysioMirror వ్యాధి నిర్ధారణ చేయదు, మందులు సూచించదు మరియు సురక్షిత పరిధిని మార్చదు. "
        "మళ్లీ ప్రారంభించే ముందు మీ ఫిజియోథెరపిస్ట్ (Dr. Meera Nair, PT) లేదా డాక్టర్‌ను సంప్రదించండి. "
        "ఛాతీ నొప్పి, తలతిరగడం, మొద్దుబారడం లేదా తీవ్రమైన వాపు ఉంటే వెంటనే అత్యవసర వైద్య సహాయం తీసుకోండి."
    ),
    "kn": (
        "ದಯವಿಟ್ಟು ತಕ್ಷಣ ವ್ಯಾಯಾಮವನ್ನು ನಿಲ್ಲಿಸಿ ಆರಾಮವಾಗಿ ವಿಶ್ರಾಂತಿ ಪಡೆಯಿರಿ. "
        "PhysioMirror ರೋಗನಿರ್ಣಯ ಮಾಡುವುದಿಲ್ಲ, ಔಷಧಿ ಸೂಚಿಸುವುದಿಲ್ಲ ಅಥವಾ ಸುರಕ್ಷಿತ ಮಿತಿಯನ್ನು ಬದಲಿಸುವುದಿಲ್ಲ. "
        "ಮತ್ತೆ ಪ್ರಾರಂಭಿಸುವ ಮೊದಲು ನಿಮ್ಮ ಫಿಸಿಯೋಥೆರಪಿಸ್ಟ್ (Dr. Meera Nair, PT) ಅಥವಾ ವೈದ್ಯರನ್ನು ಸಂಪರ್ಕಿಸಿ. "
        "ಎದೆ ನೋವು, ತಲೆತಿರುಗುವಿಕೆ, ಮರಗಟ್ಟುವಿಕೆ ಅಥವಾ ತೀವ್ರ ಊತವಿದ್ದರೆ ತಕ್ಷಣ ತುರ್ತು ವೈದ್ಯಕೀಯ ಸಹಾಯ ಪಡೆಯಿರಿ."
    ),
}

_TOPIC_REPLIES: dict[str, dict[str, str]] = {
    "setup": {
        "en": (
            "Prop your phone on the bedroom floor leaning against a wall or water bottle (0°–20° tilt) — "
            "no tripod is needed. Step back 5 to 6 feet so your whole body from head to feet fits inside "
            "the frame. Once calibrated, you will hear a chime (and see a double flashlight blink on mobile) "
            "confirming you are ready to begin."
        ),
        "hi": (
            "अपने फ़ोन को फर्श पर दीवार या पानी की बोतल के सहारे (0°–20° झुकाव पर) टिका दें — ट्राइपॉड की ज़रूरत नहीं है। "
            "5 से 6 फ़ीट पीछे खड़े हों ताकि सिर से पैर तक पूरा शरीर फ्रेम में आ जाए। "
            "सही सेट होने पर आपको घंटी की आवाज़ सुनाई देगी और आप अभ्यास शुरू कर सकते हैं।"
        ),
        "ta": (
            "உங்கள் தொலைபேசியை தரையில் சுவர் அல்லது தண்ணீர் பாட்டிலில் (0°–20° சாய்வில்) சாய்த்து வையுங்கள் — டிரைபாட் தேவையில்லை. "
            "தலை முதல் கால் வரை முழுவதும் தெரிய 5 முதல் 6 அடி பின்னால் நில்லுங்கள். "
            "சரியாக அமைந்ததும் மணி ஓசை கேட்கும், பின் தொடங்கலாம்."
        ),
        "te": (
            "మీ ఫోన్‌ను నేలపై గోడ లేదా వాటర్ బాటిల్‌కు (0°–20° వంపుతో) ఆనించి పెట్టండి — ట్రైపాడ్ అవసరం లేదు. "
            "తల నుండి కాళ్ల వరకు పూర్తిగా కనిపించేలా 5 నుండి 6 అడుగుల దూరంలో నిలబడండి. "
            "సరిగ్గా సెట్ అయ్యాక చిన్న గంట శబ్దం వినిపిస్తుంది, అప్పుడు ప్రారంభించవచ్చు."
        ),
        "kn": (
            "ನಿಮ್ಮ ಫೋನ್ ಅನ್ನು ನೆಲದ ಮೇಲೆ ಗೋಡೆ ಅಥವಾ ನೀರಿನ ಬಾಟಲಿಗೆ (0°–20° ಓರೆಯಲ್ಲಿ) ಒರಗಿಸಿ ಇಡಿ — ಟ್ರೈಪಾಡ್ ಅಗತ್ಯವಿಲ್ಲ. "
            "ತಲೆಯಿಂದ ಕಾಲಿನವರೆಗೆ ಸಂಪೂರ್ಣ ದೇಹ ಕಾಣುವಂತೆ 5 ರಿಂದ 6 ಅಡಿ ಹಿಂದೆ ನಿಲ್ಲಿ. "
            "ಸರಿಯಾಗಿ ಹೊಂದಿಕೊಂಡ ತಕ್ಷಣ ಗಂಟೆಯ ಸದ್ದು ಕೇಳಿಸುತ್ತದೆ, ಆಗ ಪ್ರಾರಂಭಿಸಬಹುದು."
        ),
    },
    "imu_calibration": {
        "en": (
            "PhysioMirror reads your phone's built-in 6-axis tilt sensor automatically during the 10-second "
            "Floor Calibration and mathematically straightens the camera angle for floor leans up to 20°. "
            "Simply keep the phone steady against a wall or bottle — no manual measuring is needed."
        ),
        "hi": (
            "10 सेकंड के फ्लोर कैलिब्रेशन के दौरान PhysioMirror फ़ोन के 6-axis झुकाव सेंसर से कोण अपने-आप पढ़ लेता है "
            "और 20° तक के झुकाव को गणितीय रूप से सीधा कर देता है। बस फ़ोन को स्थिर टिकाकर रखें।"
        ),
        "ta": (
            "10 வினாடி தரை அளவுத்திருத்தத்தில், PhysioMirror தொலைபேசியின் 6-axis சாய்வு சென்சார் மூலம் 20° சாய்வையும் "
            "தானாகவே நேராக்கி சரியான கோணத்தைக் கணக்கிடும். தொலைபேசியை அசையாமல் வைத்தால் போதும்."
        ),
        "te": (
            "10 సెకన్ల ఫ్లోర్ కాలిబ్రేషన్‌లో PhysioMirror ఫోన్ 6-axis టిల్ట్ సెన్సార్ ద్వారా 20° వంపును కూడా "
            "స్వయంచಾಲకంగా సరిచేస్తుంది. ఫోన్‌ను కదలకుండా ఉంచితే సరిపోతుంది."
        ),
        "kn": (
            "10 ಸೆಕೆಂಡ್‌ಗಳ ಫ್ಲೋರ್ ಕ್ಯಾಲಿಬ್ರೇಶನ್ ಸಮಯದಲ್ಲಿ PhysioMirror ಫೋನ್‌ನ 6-axis ಸೆನ್ಸಾರ್ ಮೂಲಕ 20° ವರೆಗಿನ "
            "ಓರೆಯನ್ನು ತಾನಾಗಿಯೇ ಸರಿಪಡಿಸುತ್ತದೆ. ಫೋನ್ ಸ್ಥಿರವಾಗಿ ಇಟ್ಟರೆ ಸಾಕು."
        ),
    },
    "clothing": {
        "en": (
            "Loose home clothes like a kurta, salwar, saree, or bright bedroom windows can temporarily cover "
            "a knee or hip joint. When visibility drops below 65%, PhysioMirror safely pauses fault alerts "
            "so it never gives false warnings. Just turn slightly to a 30° diagonal angle or face the light "
            "and tracking resumes calmly."
        ),
        "hi": (
            "कुर्ता, सलवार, साड़ी जैसे ढीले घरेलू कपड़े या पीछे की तेज़ खिड़की की रोशनी से घुटना या कूल्हा ढक सकता है। "
            "जब जोड़ साफ़ न दिखे (visibility 65% से कम), तो PhysioMirror ग़लत चेतावनी देने के बजाय सुरक्षित रूप से रुक जाता है। "
            "बस हल्का सा 30° तिरछा घूमें और ट्रैकिंग फिर से शुरू हो जाएगी।"
        ),
        "ta": (
            "குர்தா, சல்வார், சேலை போன்ற தளர்வான உடைகள் அல்லது பின்புற வெளிச்சம் மூட்டை மறைக்கலாம். "
            "தெளிவு 65% க்குக் கீழ் சென்றால், PhysioMirror தவறான எச்சரிக்கை தராமல் பாதுகாப்பாக இடைநிறுத்தும். "
            "சற்று 30° பக்கவாட்டில் திரும்பினால் மீண்டும் தொடரும்."
        ),
        "te": (
            "కుర్తా, సల్వార్, చీర వంటి వదులైన బట్టలు లేదా వెనుక నుండి వచ్చే వెలుతురు మోకాలు లేదా తుంటిని కప్పవచ్చు. "
            "స్పష్టత 65% కంటే తగ్గితే తప్పు హెచ్చరికలు ఇవ్వకుండా PhysioMirror సురక్షితంగా పాజ్ అవుతుంది. "
            "కొద్దిగా 30° పక్కకు తిరిగితే మళ్లీ సాఫీగా కొనసాగుతుంది."
        ),
        "kn": (
            "ಕುರ್ತಾ, ಸಲ್ವಾರ್, ಸೀರೆ ಮುಂತಾದ ಸಡಿಲವಾದ ಬಟ್ಟೆಗಳು ಅಥವಾ ಹಿಂಬದಿ ಬೆಳಕು ಕೀಲುಗಳನ್ನು ಮರೆಮಾಡಬಹುದು. "
            "ಸ್ಪಷ್ಟತೆ 65% ಕ್ಕಿಂತ ಕಡಿಮೆಯಾದಾಗ ತಪ್ಪು ಎಚ್ಚರಿಕೆ ನೀಡದೆ PhysioMirror ಸುರಕ್ಷಿತವಾಗಿ ವಿರಾಮ ತೆಗೆದುಕೊಳ್ಳುತ್ತದೆ. "
            "ಸ್ವಲ್ಪ 30° ಓರೆಯಾಗಿ ತಿರುಗಿದರೆ ಮತ್ತೆ ಮುಂದುವರಿಯುತ್ತದೆ."
        ),
    },
    "stop_abort": {
        "en": (
            "You can halt any exercise immediately in under a second: simply say 'Stop' (or 'Ruko' / 'रुको') "
            "out loud from across the room, or tap the large STOP button on the screen. "
            "The session stops calmly and checks your comfort level (Pain VAS 0–10)."
        ),
        "hi": (
            "आप किसी भी समय अभ्यास तुरंत रोक सकते हैं: बस ज़ोर से 'रुको' या 'Stop' बोलें, "
            "या स्क्रीन पर बड़े STOP बटन को दबाएँ। अभ्यास तुरंत शांत रूप से रुक जाएगा और आपसे आराम/दर्द का स्तर पूछा जाएगा।"
        ),
        "ta": (
            "எப்போது வேண்டுமானாலும் பயிற்சியை உடனே நிறுத்தலாம்: சத்தமாக 'நிறுத்து' அல்லது 'Stop' என்று சொல்லுங்கள், "
            "அல்லது திரையில் உள்ள பெரிய STOP பொத்தானை அழுத்துங்கள்."
        ),
        "te": (
            "ఎప్పుడైనా వ్యాయామాన్ని వెంటనే ఆపవచ్చు: గట్టిగా 'ఆపండి' లేదా 'Stop' అని చెప్పండి, "
            "లేదా స్క్రీన్‌పై ఉన్న పెద్ద STOP బటన్‌ను నొక్కండి."
        ),
        "kn": (
            "ಯಾವುದೇ ಸಮಯದಲ್ಲಿ ವ್ಯಾಯಾಮವನ್ನು ತಕ್ಷಣ ನಿಲ್ಲಿಸಬಹುದು: ಜೋರಾಗಿ 'ನಿಲ್ಲಿಸಿ' ಅಥವಾ 'Stop' ಎಂದು ಹೇಳಿ, "
            "ಅಥವಾ ಪರದೆಯ ಮೇಲಿನ ದೊಡ್ಡ STOP ಬಟನ್ ಒತ್ತಿರಿ."
        ),
    },
    "safe_rom_ceiling": {
        "en": (
            "Your Safe ROM Ceiling is the maximum joint angle prescribed specifically by your physiotherapist "
            "to protect healing tissue and grafts. If your movement passes that ceiling, PhysioMirror gives an "
            "immediate top-priority voice cue to pause depth. Only your physiotherapist can adjust this ceiling."
        ),
        "hi": (
            "Safe ROM Ceiling वह अधिकतम सुरक्षित कोण है जिसे आपके फ़िज़ियोथेरेपिस्ट ने ठीक हो रहे जोड़ की सुरक्षा के लिए तय किया है। "
            "इस सीमा के पास जाने पर ऐप तुरंत आवाज़ से रुकने का संकेत देता है। इसे केवल आपके फ़िज़ियोथेरेपिस्ट ही बदल सकते हैं।"
        ),
        "ta": (
            "Safe ROM Ceiling என்பது குணமாகும் மூட்டைப் பாதுகாக்க உங்கள் பிசியோதெரபிஸ்ட் நிர்ணயித்த அதிகபட்ச பாதுகாப்பான கோணம். "
            "இதைத் தாண்டினால் உடனே எச்சரிக்கை வரும். இதை மருத்துவர் மட்டுமே மாற்ற முடியும்."
        ),
        "te": (
            "Safe ROM Ceiling అనేది కోలుకుంటున్న కీలును రక్షించడానికి మీ ఫిజియోథెరపిస్ట్ నిర్ణయించిన గరిష్ట సురక్షిత కోణం. "
            "దీనిని దాటితే వెంటనే హెచ్చరిక వస్తుంది. దీనిని మీ ఫిజియోథెరపిస్ట్ మాత్రమే మార్చగలరు."
        ),
        "kn": (
            "Safe ROM Ceiling ಎನ್ನುವುದು ಗುಣವಾಗುತ್ತಿರುವ ಕೀಲಿನ ರಕ್ಷಣೆಗಾಗಿ ನಿಮ್ಮ ಫಿಸಿಯೋಥೆರಪಿಸ್ಟ್ ನಿಗದಿಪಡಿಸಿದ ಗರಿಷ್ಠ ಸುರಕ್ಷಿತ ಮಿತಿ. "
            "ಇದನ್ನು ಮೀರಿದರೆ ತಕ್ಷಣ ಧ್ವನಿ ಎಚ್ಚರಿಕೆ ಬರುತ್ತದೆ. ಇದನ್ನು ನಿಮ್ಮ ವೈದ್ಯರು ಮಾತ್ರ ಬದಲಿಸಬಹುದು."
        ),
    },
    "whatsapp_card": {
        "en": (
            "After finishing a workout, tap 'Share with doctor' to create your compact <=12 KB WhatsApp Doctor Card. "
            "It includes only your 7-day ROM trend, clean vs. compensated reps, alignment rate, and Pain VAS change — "
            "never any video or photos — so it sends effortlessly even on slow mobile data."
        ),
        "hi": (
            "अभ्यास पूरा होने के बाद 'Share with doctor' दबाएँ। इससे आपका हल्का (≤12 KB) व्हाट्सएप डॉक्टर कार्ड बनता है "
            "जिसमें केवल 7 दिन का प्रगति ग्राफ़, साफ़ रेप्स और दर्द स्कोर होता है — कोई फोटो या वीडियो नहीं।"
        ),
        "ta": (
            "பயிற்சி முடிந்ததும் 'Share with doctor' பொத்தானை அழுத்தினால் 12 KB-க்கு குறைவான வாட்ஸ்அப் மருத்துவர் அட்டை உருவாகும். "
            "இதில் 7 நாள் முன்னேற்றம் மற்றும் எண்கள் மட்டுமே இருக்கும் — எந்த வீடியோவும் படமும் இருக்காது."
        ),
        "te": (
            "వ్యాయామం పూర్తయ్యాక 'Share with doctor' నొక్కితే 12 KB లోపు ఉండే వాట్సాప్ డాక్టర్ కార్డ్ తయారవుతుంది. "
            "ఇందులో మీ 7 రోజుల పురోగతి వివరాలు మాత్రమే ఉంటాయి — ఎటువంటి ఫోటోలు లేదా వీడియోలు ఉండవు."
        ),
        "kn": (
            "ವ್ಯಾಯಾಮ ಮುಗಿದ ನಂತರ 'Share with doctor' ಒತ್ತಿದರೆ 12 KB ಗಿಂತ ಕಡಿಮೆ ಇರುವ ವಾಟ್ಸಾಪ್ ಡಾಕ್ಟರ್ ಕಾರ್ಡ್ ಸಿದ್ಧವಾಗುತ್ತದೆ. "
            "ಇದರಲ್ಲಿ ನಿಮ್ಮ 7 ದಿನಗಳ ಪ್ರಗತಿ ಅಂಕಿಅಂಶಗಳು ಮಾತ್ರ ಇರುತ್ತವೆ — ಯಾವುದೇ ಫೋಟೋ ಅಥವಾ ವೀಡಿಯೊ ಇರುವುದಿಲ್ಲ."
        ),
    },
    "privacy": {
        "en": (
            "Your bedroom privacy is strictly protected. PhysioMirror runs 100% offline during exercises, processes "
            "camera frames only in temporary RAM for under 16 milliseconds, and immediately discards them. "
            "No video or photos are ever recorded, saved to your phone, or uploaded to any server."
        ),
        "hi": (
            "आपकी गोपनीयता पूरी तरह सुरक्षित है। अभ्यास के दौरान PhysioMirror 100% ऑफ़लाइन चलता है और कैमरा फ्रेम "
            "केवल अस्थायी RAM में जांचकर तुरंत मिटा देता है। कोई भी वीडियो या फोटो कभी सेव या अपलोड नहीं होता।"
        ),
        "ta": (
            "உங்கள் தனியுரிமை 100% பாதுகாக்கப்படுகிறது. பயிற்சியின் போது கேமரா காட்சிகள் தற்காலிக RAM-இல் மட்டுமே "
            "செயலாக்கப்பட்டு உடனே அழிக்கப்படும். எந்த வீடியோவும் படமும் சேமிக்கப்படாது அல்லது பதிவேற்றப்படாது."
        ),
        "te": (
            "మీ గోప్యత 100% సురక్షితం. వ్యాయామం సమయంలో కెమెరా ఫ్రేమ్‌లు తాత్కాలಿಕ RAM లో మాత్రమే పరిశీలించి "
            "వెంటనే తొలగించబడతాయి. ఏ వీడియో లేదా ఫోటో ఎప్పుడూ సేవ్ చేయబడదు లేదా అప్‌లోడ్ చేయబడదు."
        ),
        "kn": (
            "ನಿಮ್ಮ ಗೌಪ್ಯತೆ 100% ಸುರಕ್ಷಿತವಾಗಿದೆ. ವ್ಯಾಯಾಮದ ಸಮಯದಲ್ಲಿ ಕ್ಯಾಮೆರಾ ಫ್ರೇಮ್‌ಗಳನ್ನು ತಾತ್ಕಾಲಿಕ RAM ನಲ್ಲಿ ಮಾತ್ರ "
            "ಬಳಸಿ ತಕ್ಷಣ ಅಳಿಸಲಾಗುತ್ತದೆ. ಯಾವುದೇ ವೀಡಿಯೊ ಅಥವಾ ಫೋಟೋ ಎಂದಿಗೂ ಸೇವ್ ಅಥವಾ ಅಪ್‌ಲೋಡ್ ಆಗುವುದಿಲ್ಲ."
        ),
    },
}

_PROTOCOL_KEYWORDS: dict[str, list[str]] = {
    "mini_box_squat": ["squat", "box squat", "mini squat", "valgus", "knee squat", "स्क्वाट"],
    "terminal_knee_extension": ["terminal knee", "tke", "knee extension", "lockout", "straighten knee", "tkr"],
    "shoulder_abduction": ["shoulder", "abduction", "frozen shoulder", "arm lift", "trap shrug", "कंधा"],
    "glute_bridge": ["glute", "bridge", "lumbar", "mat", "lower back", "ग्लूट", "ब्रिज"],
    "standing_hip_abduction": ["hip abduction", "side leg", "standing hip", "hip recovery", "कूल्हा"],
    "single_leg_stance": ["single leg", "single-leg", "balance", "stance", "ankle", "fall", "एक पैर"],
}


def _match_protocol_from_text(message_lower: str, default_protocol_id: str | None) -> str | None:
    for proto_id, keywords in _PROTOCOL_KEYWORDS.items():
        if any(kw in message_lower for kw in keywords):
            return proto_id
    if any(
        w in message_lower
        for w in [
            "how to do",
            "how do i do",
            "steps",
            "posture",
            "form",
            "exercise",
            "guide",
            "कैसे करें",
            "कैसे करूँ",
            "எப்படி செய்வது",
            "ఎలా చేయాలి",
            "ಹೇಗೆ ಮಾಡುವುದು",
        ]
    ):
        return default_protocol_id or "mini_box_squat"
    return None


def _build_protocol_guide_reply(protocol_id: str, language_code: LanguageCode) -> str:
    proto = PROTOCOLS_BY_ID[protocol_id]
    steps = proto["patient_three_step_guide"]
    name = proto["display_name"]
    hold = proto["iso_hold_duration_sec"]
    ceiling = proto["default_safe_rom_ceiling_deg"]

    if language_code == "hi":
        return (
            f"{name} के लिए सुरक्षित 3 चरण: "
            f"1) {steps[0]} 2) {steps[1]} 3) {steps[2]} "
            f"(लक्ष्य होल्ड: {hold:.1f} सेकंड, सुरक्षित सीमा: {ceiling:.0f}°। दर्द होने पर 'रुको' बोलें।)"
        )
    if language_code == "ta":
        return (
            f"{name} பாதுகாப்பான 3 படிகள்: "
            f"1) {steps[0]} 2) {steps[1]} 3) {steps[2]} "
            f"(இலக்கு நிறுத்தம்: {hold:.1f} வினாடி, பாதுகாப்பான வரம்பு: {ceiling:.0f}°)."
        )
    if language_code == "te":
        return (
            f"{name} కోసం 3 సురక్షిత దశలు: "
            f"1) {steps[0]} 2) {steps[1]} 3) {steps[2]} "
            f"(హోల్డ్ సమయం: {hold:.1f} సెకన్లు, సురక్షిత పరిధి: {ceiling:.0f}°)."
        )
    if language_code == "kn":
        return (
            f"{name} ಗಾಗಿ 3 ಸುರಕ್ಷಿತ ಹಂತಗಳು: "
            f"1) {steps[0]} 2) {steps[1]} 3) {steps[2]} "
            f"(ಹೋಲ್ಡ್ ಸಮಯ: {hold:.1f} ಸೆಕೆಂಡ್, ಸುರಕ್ಷಿತ ಮಿತಿ: {ceiling:.0f}°)."
        )
    return (
        f"Here is your safe 3-step guide for {name}: "
        f"1) {steps[0]} "
        f"2) {steps[1]} "
        f"3) {steps[2]} "
        f"Target hold is {hold:.1f}s with a clinician Safe ROM Ceiling of {ceiling:.0f}°. "
        f"Say 'Stop' anytime if you feel discomfort."
    )


def _deterministic_assistant_reply(
    request: AssistantChatRequest,
) -> tuple[str, list[str], bool]:
    """Rich multi-topic 5-language offline knowledge base for Mira Care Assistant."""
    lang = request.language_code
    msg = request.message.strip()
    lower = msg.lower()
    prompts = list(_SUGGESTED_PROMPTS[lang])

    # 1. Red-flag safety check FIRST
    if detect_safety_red_flag(msg):
        return _SAFETY_ESCALATION_REPLIES[lang], prompts[:3], True

    # 2. Loose clothing / occlusion
    if any(
        k in lower
        for k in [
            "cloth",
            "kurta",
            "salwar",
            "saree",
            "sari",
            "loose",
            "occlu",
            "pause",
            "diagonal",
            "30",
            "backlit",
            "window",
            "कपड़",
            "कुर्ता",
            "सलवार",
            "साड़ी",
            "உடை",
            "பக்கவா",
            "బట్ట",
            "ಬಟ್ಟೆ",
        ]
    ):
        return _TOPIC_REPLIES["clothing"][lang], prompts[:3], False

    # 3. Emergency stop / voice abort
    if any(
        k in lower
        for k in [
            "stop",
            "abort",
            "ruko",
            "रुको",
            "emergency",
            "halt",
            "நிறுத்து",
            "ఆపండి",
            "ನಿಲ್ಲಿಸಿ",
            "pain during",
            "दर्द होने पर",
            "வலி வந்தால்",
            "నొప్పి వస్తే",
            "ನೋವಾದರೆ",
        ]
    ):
        return _TOPIC_REPLIES["stop_abort"][lang], prompts[:3], False

    # 4. WhatsApp Doctor Card sharing
    if any(
        k in lower
        for k in [
            "whatsapp",
            "doctor card",
            "share",
            "report",
            "send",
            "12 kb",
            "12kb",
            "व्हाट्सएप",
            "डॉक्टर कार्ड",
            "रिपोर्ट",
            "வாட்ஸ்அப்",
            "மருத்துவர்",
            "వాట్సాప్",
            "డాక్టర్ కార్డ్",
            "ವಾಟ್ಸಾಪ್",
            "ಡಾಕ್ಟರ್ ಕಾರ್ಡ್",
        ]
    ):
        return _TOPIC_REPLIES["whatsapp_card"][lang], prompts[:3], False

    # 5. Zero-video privacy & offline operation
    if any(
        k in lower
        for k in [
            "privacy",
            "video",
            "record",
            "photo",
            "upload",
            "offline",
            "ram",
            "safe data",
            "गोपनीयता",
            "वीडियो",
            "தனியுரிமை",
            "గోప్యత",
            "ಗೌಪ್ಯತೆ",
        ]
    ):
        return _TOPIC_REPLIES["privacy"][lang], prompts[:3], False

    # 6. Safe ROM Ceiling
    if any(
        k in lower
        for k in [
            "ceiling",
            "safe rom",
            "rom limit",
            "max angle",
            "सीमा",
            "வரம்பு",
            "పరిధి",
            "ಮಿತಿ",
        ]
    ):
        return _TOPIC_REPLIES["safe_rom_ceiling"][lang], prompts[:3], False

    # 7. IMU tilt calibration
    if any(
        k in lower
        for k in [
            "imu",
            "tilt",
            "calibrat",
            "gyro",
            "flash",
            "lean angle",
            "झुकाव",
            "कैलिब्रेशन",
            "சாய்வு",
            "వంపు",
            "ಓರೆ",
        ]
    ):
        return _TOPIC_REPLIES["imu_calibration"][lang], prompts[:3], False

    # 8. Floor-propped setup & 5-6 ft distance
    if any(
        k in lower
        for k in [
            "floor",
            "wall",
            "bottle",
            "distance",
            "how far",
            "stand",
            "setup",
            "set up",
            "phone",
            "camera",
            "tripod",
            "feet",
            "frame",
            "फर्श",
            "दूरी",
            "कितनी दूर",
            "தரை",
            "எவ்வளவு தூரம்",
            "నేల",
            "ఎంత దూరం",
            "ನೆಲ",
            "ಎಷ್ಟು ದೂರ",
        ]
    ):
        return _TOPIC_REPLIES["setup"][lang], prompts[:3], False

    # 9. Protocol-specific guidance across all 6 protocols
    matched_proto = _match_protocol_from_text(lower, request.protocol_id)
    if matched_proto is not None:
        return _build_protocol_guide_reply(matched_proto, lang), prompts[:3], False

    # 10. General warm welcome
    welcome: dict[str, str] = {
        "en": (
            "Namaste! I am Mira, your PhysioMirror Care Assistant. I can help you prop your phone on the floor, "
            "adjust for loose home clothes, walk through your 6 clinician-prescribed exercises, explain your Safe ROM "
            "Ceiling, or share your 12 KB WhatsApp Doctor Card. What would you like help with?"
        ),
        "hi": (
            "नमस्ते! मैं मीरा हूँ, आपकी PhysioMirror सहायक। मैं फ़ोन को फर्श पर सेट करने, ढीले कपड़ों में सही कोण चुनने, "
            "आपके निर्धारित अभ्यासों के चरण समझने और 12 KB व्हाट्सएप डॉक्टर कार्ड भेजने में आपकी मदद कर सकती हूँ।"
        ),
        "ta": (
            "வணக்கம்! நான் மீரா, உங்கள் PhysioMirror உதவியாளர். தொலைபேசியை தரையில் வைப்பது, தளர்வான உடை சரிசெய்தல், "
            "உங்கள் பயிற்சி படிகள் மற்றும் 12 KB வாட்ஸ்அப் மருத்துவர் அட்டை அனுப்புவதில் உதவுவேன்."
        ),
        "te": (
            "నమస్తే! నేను మీరా, మీ PhysioMirror సహాయకురాలిని. ఫోన్ నేలపై సెట్ చేయడం, వదులైన బట్టల సర్దుబాటు, "
            "మీ వ్యాయామ దశలు మరియు 12 KB వాట్సాప్ డాక్టర్ కార్డ్ పంపడంలో సహాయం చేయగలను."
        ),
        "kn": (
            "ನಮಸ್ತೆ! ನಾನು ಮೀರಾ, ನಿಮ್ಮ PhysioMirror ಸಹಾಯಕಿ. ಫೋನ್ ನೆಲದ ಮೇಲೆ ಇಡುವುದು, ಸಡಿಲ ಬಟ್ಟೆಗಳ ಹೊಂದಾಣಿಕೆ, "
            "ನಿಮ್ಮ ವ್ಯಾಯಾಮದ ಹಂತಗಳು ಮತ್ತು 12 KB ವಾಟ್ಸಾಪ್ ಡಾಕ್ಟರ್ ಕಾರ್ಡ್ ಹಂಚಿಕೊಳ್ಳಲು ನಾನು ಸಹಾಯ ಮಾಡಬಲ್ಲೆ."
        ),
    }
    return welcome[lang], prompts[:3], False


async def generate_assistant_reply(
    request: AssistantChatRequest,
) -> AssistantChatResponse:
    """Power `POST /api/v1/assistant/chat` ("Mira" PhysioMirror Care Assistant).

    Always runs deterministic red-flag escalation FIRST. When `GEMINI_API_KEY`
    is set and no red flag was triggered, calls `gemini-helium` (`store=False`);
    otherwise uses the comprehensive 5-language deterministic knowledge base.
    """
    fallback_reply, suggested_prompts, safety_escalated = _deterministic_assistant_reply(
        request
    )

    # Hard clinical safety barrier: red-flag pain/medical queries NEVER rely on freeform LLM output.
    if safety_escalated:
        return AssistantChatResponse(
            reply=fallback_reply,
            language_code=request.language_code,
            source="deterministic-offline-fallback",
            suggested_prompts=suggested_prompts,
            safety_escalated=True,
            safety_disclaimer=SAFETY_DISCLAIMER_ASSISTANT,
        )

    settings = get_settings()
    api_key = (settings.gemini_api_key or "").strip()
    if not api_key:
        return AssistantChatResponse(
            reply=fallback_reply,
            language_code=request.language_code,
            source="deterministic-offline-fallback",
            suggested_prompts=suggested_prompts,
            safety_escalated=False,
            safety_disclaimer=SAFETY_DISCLAIMER_ASSISTANT,
        )

    active_proto = (
        PROTOCOLS_BY_ID.get(request.protocol_id) if request.protocol_id else None
    )
    proto_context = (
        f"Active prescribed protocol: {active_proto['display_name']} "
        f"(Steps: {' | '.join(active_proto['patient_three_step_guide'])}; "
        f"Hold: {active_proto['iso_hold_duration_sec']}s; "
        f"Default Safe ROM Ceiling: {active_proto['default_safe_rom_ceiling_deg']}°)."
        if active_proto
        else "No single protocol selected; patient may ask about any of the 6 PhysioMirror protocols."
    )

    target_language = _LANGUAGE_NAMES[request.language_code]
    system_instruction = (
        "You are Mira, the warm, elder-friendly PhysioMirror Care Assistant. "
        "Help patients with: floor-propped smartphone setup (5-6 ft back, 0-20 deg tilt against wall/bottle), "
        "10s IMU calibration, loose-clothing 30-degree diagonal stance when visibility < 65%, "
        "steps for the 6 prescribed protocols, Safe ROM Ceiling meaning, voice abort ('Stop'/'रुको'), "
        "<=12 KB WhatsApp Doctor Card sharing, and 100% offline zero-video RAM-only privacy. "
        "STRICT RULES: "
        "1. NEVER diagnose conditions, NEVER prescribe new exercises or medication, NEVER raise Safe ROM Ceiling, "
        "and NEVER calculate joint angles. "
        "2. Reply concisely (2-4 short, warm, easy-to-read sentences) in the target language. "
        f"3. Target language: {target_language}."
    )

    history_lines = [
        f"{turn.role.upper()}: {turn.text}" for turn in request.history[-6:]
    ]
    history_block = "\n".join(history_lines)
    prompt_text = (
        f"{proto_context}\n"
        f"{('Recent chat:\n' + history_block + '\n') if history_block else ''}"
        f"USER QUESTION: {request.message}"
    )

    try:
        output_text = await asyncio.to_thread(
            _call_gemini_interaction_sync,
            api_key,
            system_instruction,
            prompt_text,
            False,
        )
        if output_text and output_text.strip():
            return AssistantChatResponse(
                reply=output_text.strip()[:900],
                language_code=request.language_code,
                source="gemini-helium",
                suggested_prompts=suggested_prompts,
                safety_escalated=False,
                safety_disclaimer=SAFETY_DISCLAIMER_ASSISTANT,
            )
    except Exception as exc:  # pragma: no cover - network failure path
        logger.warning("Gemini assistant fallback triggered: %s", exc)

    return AssistantChatResponse(
        reply=fallback_reply,
        language_code=request.language_code,
        source="deterministic-offline-fallback",
        suggested_prompts=suggested_prompts,
        safety_escalated=False,
        safety_disclaimer=SAFETY_DISCLAIMER_ASSISTANT,
    )
