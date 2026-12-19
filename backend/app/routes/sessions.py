"""Session telemetry ingestion route (`POST /api/v1/sessions`)."""

from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.db import get_db
from app.models import ClinicianPrescription, Patient, SessionTelemetry
from app.protocols_data import PROTOCOLS
from app.schemas import SessionCreateResponse, SessionTelemetrySummary

router = APIRouter(prefix="/api/v1", tags=["sessions"])


def _ensure_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


async def _ensure_patient_exists(
    db: AsyncSession,
    patient_id: str,
    protocol_id: str,
    language_code: str,
) -> Patient:
    """Return existing patient or initialize a minimal profile for new offline-synced IDs."""
    patient = await db.scalar(select(Patient).where(Patient.patient_id == patient_id))
    if patient is not None:
        return patient

    now = datetime.now(timezone.utc)
    patient = Patient(
        patient_id=patient_id,
        display_name=patient_id,
        age=60,
        rehab_phase_label="Clinician-Prescribed Rehab",
        clinician_name="Assigned Physiotherapist",
        primary_protocol_id=protocol_id,
        preferred_language=language_code,
        baseline_week_peak_rom_deg=70.0,
        baseline_week_valgus_rate_pct=20.0,
        created_at=now,
    )
    db.add(patient)

    for proto in PROTOCOLS:
        db.add(
            ClinicianPrescription(
                patient_id=patient_id,
                protocol_id=proto["protocol_id"],
                rehab_phase_label="Clinician-Prescribed Rehab",
                target_reps=proto["default_target_reps"],
                target_sets=proto["default_target_sets"],
                target_rom_min_deg=proto["target_rom_min_deg"],
                target_rom_max_deg=proto["target_rom_max_deg"],
                safe_rom_ceiling_deg=proto["default_safe_rom_ceiling_deg"],
                hold_duration_sec=proto["iso_hold_duration_sec"],
                clinician_note="Follow clinician-prescribed safe range and controlled tempo.",
                updated_at=now,
            )
        )
    await db.flush()
    return patient


@router.post(
    "/sessions",
    response_model=SessionCreateResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_session(
    payload: SessionTelemetrySummary,
    db: AsyncSession = Depends(get_db),
) -> SessionCreateResponse:
    """Store a validated structured `SessionTelemetrySummary` (zero media)."""
    await _ensure_patient_exists(
        db=db,
        patient_id=payload.patient_id,
        protocol_id=payload.protocol_id,
        language_code=payload.language_code,
    )

    completed_utc = _ensure_utc(payload.completed_at)
    existing = await db.scalar(
        select(SessionTelemetry).where(SessionTelemetry.session_id == payload.session_id)
    )

    if existing is None:
        row = SessionTelemetry(
            session_id=payload.session_id,
            patient_id=payload.patient_id,
            protocol_id=payload.protocol_id,
            completed_at=completed_utc,
            duration_sec=payload.duration_sec,
            language_code=payload.language_code,
            imu_pitch_deg=payload.imu_pitch_deg,
            imu_roll_deg=payload.imu_roll_deg,
            clean_reps=payload.clean_reps,
            compensated_reps=payload.compensated_reps,
            target_reps=payload.target_reps,
            peak_rom_deg=payload.peak_rom_deg,
            avg_hold_sec=payload.avg_hold_sec,
            lr_asymmetry_deg=payload.lr_asymmetry_deg,
            pain_vas_before=payload.pain_vas_before,
            pain_vas_after=payload.pain_vas_after,
            aborted=payload.aborted,
            abort_reason=payload.abort_reason,
            fault_pain_rom_limit=payload.fault_counts.PAIN_ROM_LIMIT,
            fault_primary_alignment=payload.fault_counts.PRIMARY_ALIGNMENT,
            fault_postural_compensation=payload.fault_counts.POSTURAL_COMPENSATION,
            fault_fast_drop=payload.fault_counts.FAST_DROP,
            occlusion_pause_count=payload.occlusion_pause_count,
            offline_recorded=payload.offline_recorded,
        )
        db.add(row)
    else:
        # Idempotent retry support for offline sync queue
        existing.completed_at = completed_utc
        existing.duration_sec = payload.duration_sec
        existing.language_code = payload.language_code
        existing.imu_pitch_deg = payload.imu_pitch_deg
        existing.imu_roll_deg = payload.imu_roll_deg
        existing.clean_reps = payload.clean_reps
        existing.compensated_reps = payload.compensated_reps
        existing.target_reps = payload.target_reps
        existing.peak_rom_deg = payload.peak_rom_deg
        existing.avg_hold_sec = payload.avg_hold_sec
        existing.lr_asymmetry_deg = payload.lr_asymmetry_deg
        existing.pain_vas_before = payload.pain_vas_before
        existing.pain_vas_after = payload.pain_vas_after
        existing.aborted = payload.aborted
        existing.abort_reason = payload.abort_reason
        existing.fault_pain_rom_limit = payload.fault_counts.PAIN_ROM_LIMIT
        existing.fault_primary_alignment = payload.fault_counts.PRIMARY_ALIGNMENT
        existing.fault_postural_compensation = payload.fault_counts.POSTURAL_COMPENSATION
        existing.fault_fast_drop = payload.fault_counts.FAST_DROP
        existing.occlusion_pause_count = payload.occlusion_pause_count
        existing.offline_recorded = payload.offline_recorded

    await db.commit()

    return SessionCreateResponse(
        status="recorded",
        session_id=payload.session_id,
        patient_id=payload.patient_id,
        protocol_id=payload.protocol_id,
        completed_at=completed_utc,
        zero_video_verified=True,
    )
