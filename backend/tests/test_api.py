"""Comprehensive API, Zero-Video privacy, clinical safety, and SVG Doctor Card tests."""

from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path
import xml.etree.ElementTree as ET

import httpx
import pytest
import pytest_asyncio

from app.config import MAX_DOCTOR_CARD_SVG_BYTES, Settings
from app.db import configure_db_manager, get_db_manager
from app.main import create_app


@pytest_asyncio.fixture
async def client(tmp_path: Path):
    """Yield an AsyncClient wired to a fresh isolated SQLite DB per test."""
    db_file = tmp_path / "test_physiomirror.db"
    test_settings = Settings(
        database_url=f"sqlite+aiosqlite:///{db_file}",
        gemini_api_key="",
        cors_origins="*",
    )
    manager = configure_db_manager(test_settings)
    await manager.init_and_seed()

    app = create_app()
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://testserver") as ac:
        yield ac

    await get_db_manager().dispose()


# ---------------------------------------------------------------------------
# 1. Config & Health
# ---------------------------------------------------------------------------


def test_config_database_url_normalization():
    default_cfg = Settings(database_url=None)
    url, kwargs, mode = default_cfg.normalized_database_config()
    assert url == "sqlite+aiosqlite:///./physiomirror.db"
    assert kwargs == {}
    assert mode == "local-sqlite"

    neon_cfg = Settings(
        database_url=(
            "postgresql://neondb_owner:secret@ep-frosty-forest-12345.ap-southeast-1.aws.neon.tech/"
            "neondb?sslmode=require&channel_binding=require"
        )
    )
    neon_url, neon_kwargs, neon_mode = neon_cfg.normalized_database_config()
    assert neon_url.startswith("postgresql+asyncpg://")
    assert "sslmode" not in neon_url
    assert "channel_binding" not in neon_url
    assert neon_kwargs == {"ssl": "require"}
    assert neon_mode == "neon-postgres"


@pytest.mark.asyncio
async def test_health_endpoint(client: httpx.AsyncClient):
    res = await client.get("/health")
    assert res.status_code == 200
    body = res.json()
    assert body["status"] == "ok"
    assert body["db_mode"] == "local-sqlite"
    assert body["zero_video_policy_active"] is True
    assert body["max_payload_bytes"] == 32_768
    assert body["gemini_model"] == "gemini-helium"


# ---------------------------------------------------------------------------
# 2. Protocol Catalog (All 6 Locked Protocols + 5-Language Matrix)
# ---------------------------------------------------------------------------


@pytest.mark.asyncio
async def test_protocols_endpoint_returns_all_six_locked_protocols(client: httpx.AsyncClient):
    res = await client.get("/api/v1/protocols")
    assert res.status_code == 200
    data = res.json()
    assert data["count"] == 6
    assert data["occlusion_visibility_threshold"] == 0.65
    assert "रुको" in data["emergency_abort_keywords"]
    assert "stop" in data["emergency_abort_keywords"]

    ids = [p["protocol_id"] for p in data["protocols"]]
    assert ids == [
        "mini_box_squat",
        "terminal_knee_extension",
        "shoulder_abduction",
        "glute_bridge",
        "standing_hip_abduction",
        "single_leg_stance",
    ]
    # Verify all 11 locked cues exist in all 5 languages
    for cue_key, langs in data["voice_cue_matrix"].items():
        assert set(langs.keys()) == {"en", "hi", "ta", "te", "kn"}, f"Missing lang in {cue_key}"


# ---------------------------------------------------------------------------
# 3. Zero-Video Privacy Middleware (415 & 413)
# ---------------------------------------------------------------------------


@pytest.mark.asyncio
@pytest.mark.parametrize(
    "content_type",
    [
        "image/jpeg",
        "image/png",
        "video/mp4",
        "video/webm",
        "multipart/form-data; boundary=----PhysioBoundary",
    ],
)
async def test_zero_video_middleware_rejects_raw_media_with_415(
    client: httpx.AsyncClient,
    content_type: str,
):
    res = await client.post(
        "/api/v1/sessions",
        content=b"fake-media-bytes",
        headers={"Content-Type": content_type},
    )
    assert res.status_code == 415
    assert res.json() == {
        "error": "ZERO_VIDEO_POLICY",
        "detail": "Raw media uploads are strictly prohibited by PhysioMirror privacy policy.",
    }


@pytest.mark.asyncio
async def test_zero_video_middleware_rejects_payload_over_32kb_with_413(
    client: httpx.AsyncClient,
):
    oversized_body = b'{"padding": "' + (b"A" * 33_000) + b'"}'
    assert len(oversized_body) > 32_768
    res = await client.post(
        "/api/v1/sessions",
        content=oversized_body,
        headers={"Content-Type": "application/json"},
    )
    assert res.status_code == 413
    assert res.json() == {
        "error": "PAYLOAD_TOO_LARGE",
        "detail": "Telemetry payloads must remain under 32 KB.",
    }

    # Also verify chunked/streamed body without Content-Length is rejected with 413
    async def oversized_stream():
        for _ in range(10):
            yield b"B" * 4_000

    streamed_res = await client.post(
        "/api/v1/sessions",
        content=oversized_stream(),
        headers={"Content-Type": "application/json"},
    )
    assert streamed_res.status_code == 413
    assert streamed_res.json()["error"] == "PAYLOAD_TOO_LARGE"


# ---------------------------------------------------------------------------
# 4. Session Creation & Strict extra="forbid" Validation
# ---------------------------------------------------------------------------


def _sample_session_payload(session_id: str = "sess_live_001") -> dict:
    return {
        "session_id": session_id,
        "patient_id": "pat_ramesh_01",
        "protocol_id": "mini_box_squat",
        "completed_at": datetime.now(timezone.utc).isoformat(),
        "duration_sec": 245,
        "language_code": "hi",
        "imu_pitch_deg": 17.4,
        "imu_roll_deg": 0.6,
        "clean_reps": 10,
        "compensated_reps": 2,
        "target_reps": 12,
        "peak_rom_deg": 90.5,
        "avg_hold_sec": 1.6,
        "lr_asymmetry_deg": 2.8,
        "pain_vas_before": 3,
        "pain_vas_after": 1,
        "aborted": False,
        "abort_reason": None,
        "fault_counts": {
            "PAIN_ROM_LIMIT": 0,
            "PRIMARY_ALIGNMENT": 1,
            "POSTURAL_COMPENSATION": 1,
            "FAST_DROP": 0,
        },
        "occlusion_pause_count": 1,
        "offline_recorded": True,
    }


@pytest.mark.asyncio
async def test_create_session_valid_and_strict_extra_forbid(client: httpx.AsyncClient):
    valid_payload = _sample_session_payload()
    res = await client.post("/api/v1/sessions", json=valid_payload)
    assert res.status_code == 201
    body = res.json()
    assert body["status"] == "recorded"
    assert body["session_id"] == "sess_live_001"
    assert body["patient_id"] == "pat_ramesh_01"
    assert body["zero_video_verified"] is True

    # Extra undocumented field MUST be rejected by Pydantic extra="forbid" with 422
    forbidden_payload = _sample_session_payload(session_id="sess_bad_extra")
    forbidden_payload["frame_base64"] = "data:image/jpeg;base64,/9j/4AAQ"
    bad_res = await client.post("/api/v1/sessions", json=forbidden_payload)
    assert bad_res.status_code == 422


# ---------------------------------------------------------------------------
# 5. Seeded Slide 6 Progress & Live Post-Session Reflection
# ---------------------------------------------------------------------------


@pytest.mark.asyncio
async def test_patient_progress_seeded_metrics_and_live_update(client: httpx.AsyncClient):
    # Check seeded Week 4 Post-ACL demo patient matches Slide 6 metrics
    res = await client.get("/api/v1/patients/pat_ramesh_01/progress")
    assert res.status_code == 200
    p = res.json()
    assert p["display_name"] == "Sunita Sharma"
    assert p["age"] == 62
    assert p["rehab_phase_label"] == "Post-ACL Week 4"
    assert p["clinician_name"] == "Dr. Meera Nair, PT"
    assert p["adherence_days"] == 6
    assert p["adherence_label"] == "6/7 Days"
    assert p["clean_reps"] == 164
    assert p["compensated_reps"] == 22
    assert p["total_reps"] == 186
    assert p["peak_rom_deg"] == 88.4
    assert p["peak_rom_delta_deg"] == 12.1
    assert round(p["valgus_rate_pct"]) == 9
    assert p["valgus_rate_previous_pct"] == 28.0
    assert p["lr_asymmetry_deg"] == 3.2
    assert p["pain_vas_start"] == 4
    assert p["pain_vas_current"] == 2
    assert [pt["day_label"] for pt in p["trend_7d"]] == ["D1", "D2", "D3", "D4", "D5", "D6", "D7"]
    assert len(p["prescriptions"]) == 6

    # Now log a new live session and confirm metrics reflect it immediately
    post_res = await client.post("/api/v1/sessions", json=_sample_session_payload("sess_live_002"))
    assert post_res.status_code == 201

    updated = (await client.get("/api/v1/patients/pat_ramesh_01/progress")).json()
    assert updated["total_sessions"] == 7
    assert updated["clean_reps"] == 174
    assert updated["compensated_reps"] == 24
    assert updated["peak_rom_deg"] == 90.5
    assert updated["lr_asymmetry_deg"] == 2.8
    assert updated["pain_vas_current"] == 1

    # Unknown patient returns 404
    not_found = await client.get("/api/v1/patients/pat_unknown_99/progress")
    assert not_found.status_code == 404


# ---------------------------------------------------------------------------
# 6. Clinician Prescription PATCH (Safe ROM Ceiling Persistence)
# ---------------------------------------------------------------------------


@pytest.mark.asyncio
async def test_patch_prescription_updates_safe_rom_ceiling_persistently(
    client: httpx.AsyncClient,
):
    patch_res = await client.patch(
        "/api/v1/patients/pat_ramesh_01/prescriptions/mini_box_squat",
        json={
            "safe_rom_ceiling_deg": 100.0,
            "target_reps": 14,
            "hold_duration_sec": 2.0,
            "clinician_note": "Cleared to 100 deg ceiling in Week 5; maintain slow eccentric.",
        },
    )
    assert patch_res.status_code == 200
    updated = patch_res.json()
    assert updated["safe_rom_ceiling_deg"] == 100.0
    assert updated["target_reps"] == 14
    assert updated["hold_duration_sec"] == 2.0
    assert "Week 5" in updated["clinician_note"]

    # Confirm persisted in GET /progress
    progress = (await client.get("/api/v1/patients/pat_ramesh_01/progress")).json()
    squat_rx = next(
        rx for rx in progress["prescriptions"] if rx["protocol_id"] == "mini_box_squat"
    )
    assert squat_rx["safe_rom_ceiling_deg"] == 100.0
    assert squat_rx["target_reps"] == 14

    # Invalid ceiling lower than target_rom_max_deg (85.0) must fail with 422
    invalid_res = await client.patch(
        "/api/v1/patients/pat_ramesh_01/prescriptions/mini_box_squat",
        json={"safe_rom_ceiling_deg": 70.0},
    )
    assert invalid_res.status_code == 422


# ---------------------------------------------------------------------------
# 7. Multilingual Clinical Summary (All 5 Languages)
# ---------------------------------------------------------------------------


@pytest.mark.asyncio
@pytest.mark.parametrize(
    ("lang", "expected_snippet"),
    [
        ("en", "Sunita Sharma"),
        ("hi", "बहुत बढ़िया प्रगति"),
        ("ta", "மிகச் சிறந்த முன்னேற்றம்"),
        ("te", "అద్భుతమైన పురోగతి"),
        ("kn", "ತುಂಬಾ ಉತ್ತಮ ಪ್ರಗತಿ"),
    ],
)
async def test_clinical_summary_all_five_languages(
    client: httpx.AsyncClient,
    lang: str,
    expected_snippet: str,
):
    res = await client.post(
        "/api/v1/reports/summary",
        json={
            "patient_id": "pat_ramesh_01",
            "language_code": lang,
            "protocol_id": "mini_box_squat",
        },
    )
    assert res.status_code == 200
    body = res.json()
    assert body["patient_id"] == "pat_ramesh_01"
    assert body["language_code"] == lang
    assert body["source"] == "deterministic-offline-fallback"
    assert expected_snippet in body["patient_encouragement"]
    assert "88.4°" in body["clinician_note"]
    assert "Not a diagnostic" in body["safety_disclaimer"]


# ---------------------------------------------------------------------------
# 8. Mira Care Assistant Chat (Setup, Loose Clothing, & Pain Red-Flag Escalation)
# ---------------------------------------------------------------------------


@pytest.mark.asyncio
async def test_assistant_chat_setup_clothing_and_red_flag_escalation(
    client: httpx.AsyncClient,
):
    # Setup distance question
    setup_res = await client.post(
        "/api/v1/assistant/chat",
        json={
            "patient_id": "pat_ramesh_01",
            "language_code": "en",
            "protocol_id": "mini_box_squat",
            "message": "How far should I stand from the phone on the floor?",
            "history": [],
        },
    )
    assert setup_res.status_code == 200
    setup_data = setup_res.json()
    assert setup_data["safety_escalated"] is False
    assert "5 to 6 feet" in setup_data["reply"]
    assert len(setup_data["suggested_prompts"]) >= 3
    assert "Guidance aid only" in setup_data["safety_disclaimer"]

    # Loose clothing / kurta occlusion question
    cloth_res = await client.post(
        "/api/v1/assistant/chat",
        json={
            "patient_id": "pat_ramesh_01",
            "language_code": "en",
            "protocol_id": "mini_box_squat",
            "message": "Why did tracking pause when I wear a loose kurta?",
            "history": [],
        },
    )
    assert cloth_res.status_code == 200
    cloth_data = cloth_res.json()
    assert cloth_data["safety_escalated"] is False
    assert "30°" in cloth_data["reply"]

    # Pain red-flag escalation MUST set safety_escalated == True
    pain_res = await client.post(
        "/api/v1/assistant/chat",
        json={
            "patient_id": "pat_ramesh_01",
            "language_code": "en",
            "protocol_id": "mini_box_squat",
            "message": "I have sharp pain and swelling in my knee right now, should I keep going?",
            "history": [],
        },
    )
    assert pain_res.status_code == 200
    pain_data = pain_res.json()
    assert pain_data["safety_escalated"] is True
    assert "stop exercising" in pain_data["reply"].lower()
    assert "physiotherapist" in pain_data["reply"].lower()

    # Diagnosis request MUST also escalate safely
    diag_res = await client.post(
        "/api/v1/assistant/chat",
        json={
            "patient_id": "pat_ramesh_01",
            "language_code": "hi",
            "protocol_id": "mini_box_squat",
            "message": "Can you diagnose if my ACL ligament is torn?",
            "history": [],
        },
    )
    assert diag_res.status_code == 200
    diag_data = diag_res.json()
    assert diag_data["safety_escalated"] is True
    assert diag_data["language_code"] == "hi"


# ---------------------------------------------------------------------------
# 9. <=12 KB SVG WhatsApp Doctor Card
# ---------------------------------------------------------------------------


@pytest.mark.asyncio
async def test_doctor_card_svg_valid_and_under_12kb(client: httpx.AsyncClient):
    res = await client.get("/api/v1/patients/pat_ramesh_01/doctor-card.svg")
    assert res.status_code == 200
    assert res.headers["content-type"].startswith("image/svg+xml")
    assert res.headers["x-physiomirror-zero-video"] == "true"

    svg_bytes = res.content
    assert len(svg_bytes) <= MAX_DOCTOR_CARD_SVG_BYTES, (
        f"SVG exceeded 12 KB budget: {len(svg_bytes)} bytes"
    )

    # Confirm valid XML & SVG root
    root = ET.fromstring(svg_bytes)
    assert root.tag.endswith("svg")

    svg_text = svg_bytes.decode("utf-8")
    assert "Sunita Sharma" in svg_text
    assert "6/7 Days" in svg_text
    assert "88.4°" in svg_text
    assert "9%" in svg_text
    assert "<polyline" in svg_text
    # Zero patient imagery allowed
    assert "<image" not in svg_text.lower()


@pytest.mark.asyncio
@pytest.mark.parametrize(
    ("lang", "message", "expected_substring"),
    [
        ("hi", "व्हाट्सएप पर डॉक्टर कार्ड कैसे भेजूँ?", "12 KB"),
        ("ta", "என் வீடியோ சேமிக்கப்படுமா? தனியுரிமை எப்படி?", "RAM"),
        ("te", "వదులుగా ఉన్న బట్టల వల్ల ఎందుకు ఆగింది?", "30°"),
        ("kn", "ಫೋನ್‌ನಿಂದ ನಾನು ಎಷ್ಟು ದೂರ ನಿಲ್ಲಬೇಕು?", "5 ರಿಂದ 6"),
    ],
)
async def test_assistant_chat_multilingual_offline_topics(
    client: httpx.AsyncClient,
    lang: str,
    message: str,
    expected_substring: str,
):
    res = await client.post(
        "/api/v1/assistant/chat",
        json={
            "patient_id": "pat_ramesh_01",
            "language_code": lang,
            "protocol_id": "glute_bridge",
            "message": message,
            "history": [],
        },
    )
    assert res.status_code == 200
    body = res.json()
    assert body["language_code"] == lang
    assert body["safety_escalated"] is False
    assert expected_substring in body["reply"]

