"""Strict Pydantic v2 schemas matching `docs/SPEC_LOCK.md` verbatim.

All request models enforce `ConfigDict(extra="forbid")` so undocumented fields
or binary/base64 media payloads are rejected at validation time.
"""

from __future__ import annotations

from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

ProtocolId = Literal[
    "mini_box_squat",
    "terminal_knee_extension",
    "shoulder_abduction",
    "glute_bridge",
    "standing_hip_abduction",
    "single_leg_stance",
]

LanguageCode = Literal["en", "hi", "ta", "te", "kn"]

AiSource = Literal["gemini-helium", "deterministic-offline-fallback"]


class FaultCounts(BaseModel):
    """Per-session fault totals matching the 4-level Clinical Priority Queue."""

    model_config = ConfigDict(extra="forbid")

    PAIN_ROM_LIMIT: int = Field(default=0, ge=0, le=500)
    PRIMARY_ALIGNMENT: int = Field(default=0, ge=0, le=500)
    POSTURAL_COMPENSATION: int = Field(default=0, ge=0, le=500)
    FAST_DROP: int = Field(default=0, ge=0, le=500)


class SessionTelemetrySummary(BaseModel):
    """Validated post-session telemetry payload (`POST /api/v1/sessions`).

    Zero media fields permitted. Matches `SPEC_LOCK.md` section 3.1 verbatim.
    """

    model_config = ConfigDict(extra="forbid")

    session_id: str = Field(..., min_length=1, max_length=64)
    patient_id: str = Field(..., min_length=1, max_length=64)
    protocol_id: ProtocolId
    completed_at: datetime
    duration_sec: int = Field(..., ge=0, le=7200)
    language_code: LanguageCode = "en"
    imu_pitch_deg: float = Field(..., ge=-45.0, le=45.0)
    imu_roll_deg: float = Field(..., ge=-45.0, le=45.0)
    clean_reps: int = Field(..., ge=0, le=500)
    compensated_reps: int = Field(..., ge=0, le=500)
    target_reps: int = Field(..., ge=1, le=500)
    peak_rom_deg: float = Field(..., ge=0.0, le=220.0)
    avg_hold_sec: float = Field(..., ge=0.0, le=120.0)
    lr_asymmetry_deg: float = Field(..., ge=0.0, le=90.0)
    pain_vas_before: int = Field(..., ge=0, le=10)
    pain_vas_after: int = Field(..., ge=0, le=10)
    aborted: bool = False
    abort_reason: str | None = Field(default=None, max_length=120)
    fault_counts: FaultCounts
    occlusion_pause_count: int = Field(default=0, ge=0, le=500)
    offline_recorded: bool = True


class SessionCreateResponse(BaseModel):
    """Response returned when a structured session telemetry summary is stored."""

    model_config = ConfigDict(extra="forbid")

    status: Literal["recorded"] = "recorded"
    session_id: str
    patient_id: str
    protocol_id: ProtocolId
    completed_at: datetime
    zero_video_verified: bool = True


class ClinicianPrescriptionUpdate(BaseModel):
    """Partial or full physician update to a protocol prescription (`PATCH`)."""

    model_config = ConfigDict(extra="forbid")

    rehab_phase_label: str | None = Field(default=None, min_length=1, max_length=100)
    target_reps: int | None = Field(default=None, ge=1, le=100)
    target_sets: int | None = Field(default=None, ge=1, le=10)
    target_rom_min_deg: float | None = Field(default=None, ge=0.0, le=200.0)
    target_rom_max_deg: float | None = Field(default=None, ge=0.0, le=200.0)
    safe_rom_ceiling_deg: float | None = Field(default=None, ge=5.0, le=210.0)
    hold_duration_sec: float | None = Field(default=None, ge=0.5, le=60.0)
    clinician_note: str | None = Field(default=None, max_length=400)

    @model_validator(mode="after")
    def validate_rom_ordering(self) -> "ClinicianPrescriptionUpdate":
        if (
            self.target_rom_min_deg is not None
            and self.target_rom_max_deg is not None
            and self.target_rom_min_deg > self.target_rom_max_deg
        ):
            raise ValueError("target_rom_min_deg cannot exceed target_rom_max_deg")
        if (
            self.target_rom_max_deg is not None
            and self.safe_rom_ceiling_deg is not None
            and self.safe_rom_ceiling_deg < self.target_rom_max_deg
        ):
            raise ValueError("safe_rom_ceiling_deg cannot be lower than target_rom_max_deg")
        return self


class ClinicianPrescriptionResponse(BaseModel):
    """Matches `SPEC_LOCK.md` section 3.2 verbatim."""

    model_config = ConfigDict(extra="forbid")

    patient_id: str
    protocol_id: ProtocolId
    rehab_phase_label: str
    target_reps: int
    target_sets: int
    target_rom_min_deg: float
    target_rom_max_deg: float
    safe_rom_ceiling_deg: float
    hold_duration_sec: float
    clinician_note: str
    updated_at: datetime


class DailyTrendPoint(BaseModel):
    """Single day point in the 7-day (`D1..D7`) ROM & adherence trend."""

    model_config = ConfigDict(extra="forbid")

    day_label: str
    date: str
    completed: bool
    sessions_count: int
    peak_rom_deg: float | None
    clean_reps: int
    compensated_reps: int


class PatientProgressResponse(BaseModel):
    """Aggregated patient progress returned by `GET /api/v1/patients/{patient_id}/progress`."""

    model_config = ConfigDict(extra="forbid")

    patient_id: str
    display_name: str
    age: int
    rehab_phase_label: str
    clinician_name: str
    primary_protocol_id: ProtocolId
    preferred_language: LanguageCode
    adherence_days: int
    adherence_window_days: int = 7
    adherence_label: str
    total_sessions: int
    clean_reps: int
    compensated_reps: int
    total_reps: int
    clean_rep_rate_pct: float
    peak_rom_deg: float
    peak_rom_delta_deg: float
    peak_rom_baseline_deg: float
    valgus_rate_pct: float
    valgus_rate_previous_pct: float
    lr_asymmetry_deg: float
    pain_vas_start: int
    pain_vas_current: int
    fault_breakdown: FaultCounts
    trend_7d: list[DailyTrendPoint]
    recent_sessions: list[SessionTelemetrySummary]
    prescriptions: list[ClinicianPrescriptionResponse]
    safety_disclaimer: str


class ClinicalSummaryRequest(BaseModel):
    """Request body for `POST /api/v1/reports/summary`."""

    model_config = ConfigDict(extra="forbid")

    patient_id: str = Field(..., min_length=1, max_length=64)
    language_code: LanguageCode = "en"
    protocol_id: ProtocolId | None = None


class ClinicalSummaryResponse(BaseModel):
    """Matches `SPEC_LOCK.md` section 3.3 verbatim."""

    model_config = ConfigDict(extra="forbid")

    patient_id: str
    language_code: LanguageCode
    source: AiSource
    patient_encouragement: str
    clinician_note: str
    safety_disclaimer: str


class AssistantHistoryTurn(BaseModel):
    """Single conversational turn in `AssistantChatRequest.history`."""

    model_config = ConfigDict(extra="forbid")

    role: Literal["user", "assistant"]
    text: str = Field(..., min_length=1, max_length=1000)


class AssistantChatRequest(BaseModel):
    """Matches `SPEC_LOCK.md` section 3.4 verbatim."""

    model_config = ConfigDict(extra="forbid")

    patient_id: str = Field(default="pat_ramesh_01", min_length=1, max_length=64)
    language_code: LanguageCode = "en"
    protocol_id: ProtocolId | None = None
    message: str = Field(..., min_length=1, max_length=1000)
    history: list[AssistantHistoryTurn] = Field(default_factory=list, max_length=12)


class AssistantChatResponse(BaseModel):
    """Matches `SPEC_LOCK.md` section 3.4 verbatim."""

    model_config = ConfigDict(extra="forbid")

    reply: str
    language_code: LanguageCode
    source: AiSource
    suggested_prompts: list[str]
    safety_escalated: bool
    safety_disclaimer: str


class ProtocolCatalogResponse(BaseModel):
    """Response for `GET /api/v1/protocols`."""

    model_config = ConfigDict(extra="forbid")

    count: int
    occlusion_visibility_threshold: float
    emergency_abort_keywords: list[str]
    protocols: list[dict[str, Any]]
    voice_cue_matrix: dict[str, dict[str, str]]


class HealthResponse(BaseModel):
    """Response for `GET /health`."""

    model_config = ConfigDict(extra="forbid")

    status: Literal["ok"] = "ok"
    service: str = "physiomirror-backend"
    db_mode: str
    zero_video_policy_active: bool = True
    max_payload_bytes: int
    gemini_configured: bool
    gemini_model: str
