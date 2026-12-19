"""Live patient progress aggregation across seeded and newly recorded sessions."""

from __future__ import annotations

from datetime import datetime, timedelta, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import ClinicianPrescription, Patient, SessionTelemetry
from app.protocols_data import PROTOCOLS, SAFETY_DISCLAIMER_FULL
from app.schemas import (
    ClinicianPrescriptionResponse,
    DailyTrendPoint,
    FaultCounts,
    PatientProgressResponse,
    SessionTelemetrySummary,
)

_PROTOCOL_ORDER: dict[str, int] = {
    proto["protocol_id"]: idx for idx, proto in enumerate(PROTOCOLS)
}


def _ensure_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def session_row_to_schema(row: SessionTelemetry) -> SessionTelemetrySummary:
    """Convert a SQLAlchemy `SessionTelemetry` row to strict Pydantic schema."""
    return SessionTelemetrySummary(
        session_id=row.session_id,
        patient_id=row.patient_id,
        protocol_id=row.protocol_id,  # type: ignore[arg-type]
        completed_at=_ensure_utc(row.completed_at),
        duration_sec=row.duration_sec,
        language_code=row.language_code,  # type: ignore[arg-type]
        imu_pitch_deg=row.imu_pitch_deg,
        imu_roll_deg=row.imu_roll_deg,
        clean_reps=row.clean_reps,
        compensated_reps=row.compensated_reps,
        target_reps=row.target_reps,
        peak_rom_deg=row.peak_rom_deg,
        avg_hold_sec=row.avg_hold_sec,
        lr_asymmetry_deg=row.lr_asymmetry_deg,
        pain_vas_before=row.pain_vas_before,
        pain_vas_after=row.pain_vas_after,
        aborted=row.aborted,
        abort_reason=row.abort_reason,
        fault_counts=FaultCounts(
            PAIN_ROM_LIMIT=row.fault_pain_rom_limit,
            PRIMARY_ALIGNMENT=row.fault_primary_alignment,
            POSTURAL_COMPENSATION=row.fault_postural_compensation,
            FAST_DROP=row.fault_fast_drop,
        ),
        occlusion_pause_count=row.occlusion_pause_count,
        offline_recorded=row.offline_recorded,
    )


def prescription_row_to_schema(row: ClinicianPrescription) -> ClinicianPrescriptionResponse:
    """Convert a SQLAlchemy `ClinicianPrescription` row to strict Pydantic schema."""
    return ClinicianPrescriptionResponse(
        patient_id=row.patient_id,
        protocol_id=row.protocol_id,  # type: ignore[arg-type]
        rehab_phase_label=row.rehab_phase_label,
        target_reps=row.target_reps,
        target_sets=row.target_sets,
        target_rom_min_deg=row.target_rom_min_deg,
        target_rom_max_deg=row.target_rom_max_deg,
        safe_rom_ceiling_deg=row.safe_rom_ceiling_deg,
        hold_duration_sec=row.hold_duration_sec,
        clinician_note=row.clinician_note,
        updated_at=_ensure_utc(row.updated_at),
    )


async def build_patient_progress(
    db: AsyncSession,
    patient_id: str,
) -> PatientProgressResponse | None:
    """Aggregate live 7-day progress metrics, prescriptions, and recent sessions."""
    patient = await db.scalar(select(Patient).where(Patient.patient_id == patient_id))
    if patient is None:
        return None

    prescription_rows = list(
        await db.scalars(
            select(ClinicianPrescription).where(
                ClinicianPrescription.patient_id == patient_id
            )
        )
    )
    prescription_rows.sort(key=lambda r: _PROTOCOL_ORDER.get(r.protocol_id, 999))

    session_rows = list(
        await db.scalars(
            select(SessionTelemetry)
            .where(SessionTelemetry.patient_id == patient_id)
            .order_by(SessionTelemetry.completed_at.asc())
        )
    )

    today_utc = datetime.now(timezone.utc).date()
    if session_rows:
        latest_date = max(_ensure_utc(s.completed_at).date() for s in session_rows)
        window_end = max(today_utc, latest_date)
    else:
        window_end = today_utc

    window_dates = [window_end - timedelta(days=offset) for offset in range(6, -1, -1)]
    window_date_set = set(window_dates)

    # Group sessions by UTC date for D1..D7 trend points
    by_date: dict = {d: [] for d in window_dates}
    for row in session_rows:
        row_date = _ensure_utc(row.completed_at).date()
        if row_date in window_date_set:
            by_date[row_date].append(row)

    trend_7d: list[DailyTrendPoint] = []
    adherence_days = 0
    for idx, day_date in enumerate(window_dates, start=1):
        day_rows = by_date[day_date]
        completed = len(day_rows) > 0
        if completed:
            adherence_days += 1
        primary_day_rows = [
            r for r in day_rows if r.protocol_id == patient.primary_protocol_id
        ]
        rom_source_rows = primary_day_rows or day_rows
        day_peak_rom = (
            round(max(r.peak_rom_deg for r in rom_source_rows), 1)
            if rom_source_rows
            else None
        )
        trend_7d.append(
            DailyTrendPoint(
                day_label=f"D{idx}",
                date=day_date.isoformat(),
                completed=completed,
                sessions_count=len(day_rows),
                peak_rom_deg=day_peak_rom,
                clean_reps=sum(r.clean_reps for r in day_rows),
                compensated_reps=sum(r.compensated_reps for r in day_rows),
            )
        )

    clean_reps = sum(r.clean_reps for r in session_rows)
    compensated_reps = sum(r.compensated_reps for r in session_rows)
    total_reps = clean_reps + compensated_reps
    clean_rep_rate_pct = round((clean_reps / total_reps) * 100.0, 1) if total_reps > 0 else 0.0

    fault_breakdown = FaultCounts(
        PAIN_ROM_LIMIT=sum(r.fault_pain_rom_limit for r in session_rows),
        PRIMARY_ALIGNMENT=sum(r.fault_primary_alignment for r in session_rows),
        POSTURAL_COMPENSATION=sum(r.fault_postural_compensation for r in session_rows),
        FAST_DROP=sum(r.fault_fast_drop for r in session_rows),
    )

    # Primary protocol peak ROM & valgus metrics
    primary_sessions = [
        r for r in session_rows if r.protocol_id == patient.primary_protocol_id
    ]
    rom_rows = primary_sessions or session_rows
    peak_rom_deg = (
        round(max(r.peak_rom_deg for r in rom_rows), 1)
        if rom_rows
        else round(patient.baseline_week_peak_rom_deg, 1)
    )
    peak_rom_delta_deg = round(peak_rom_deg - patient.baseline_week_peak_rom_deg, 1)

    primary_total_reps = sum(r.clean_reps + r.compensated_reps for r in rom_rows)
    primary_alignment_faults = sum(r.fault_primary_alignment for r in rom_rows)
    valgus_rate_pct = (
        round((primary_alignment_faults / primary_total_reps) * 100.0, 1)
        if primary_total_reps > 0
        else 0.0
    )

    if session_rows:
        earliest_session = session_rows[0]
        latest_session = session_rows[-1]
        lr_asymmetry_deg = round(latest_session.lr_asymmetry_deg, 1)
        pain_vas_start = earliest_session.pain_vas_before
        pain_vas_current = latest_session.pain_vas_after
    else:
        lr_asymmetry_deg = 0.0
        pain_vas_start = 0
        pain_vas_current = 0

    recent_sessions = [
        session_row_to_schema(row) for row in reversed(session_rows[-10:])
    ]

    return PatientProgressResponse(
        patient_id=patient.patient_id,
        display_name=patient.display_name,
        age=patient.age,
        rehab_phase_label=patient.rehab_phase_label,
        clinician_name=patient.clinician_name,
        primary_protocol_id=patient.primary_protocol_id,  # type: ignore[arg-type]
        preferred_language=patient.preferred_language,  # type: ignore[arg-type]
        adherence_days=adherence_days,
        adherence_window_days=7,
        adherence_label=f"{adherence_days}/7 Days",
        total_sessions=len(session_rows),
        clean_reps=clean_reps,
        compensated_reps=compensated_reps,
        total_reps=total_reps,
        clean_rep_rate_pct=clean_rep_rate_pct,
        peak_rom_deg=peak_rom_deg,
        peak_rom_delta_deg=peak_rom_delta_deg,
        peak_rom_baseline_deg=round(patient.baseline_week_peak_rom_deg, 1),
        valgus_rate_pct=valgus_rate_pct,
        valgus_rate_previous_pct=round(patient.baseline_week_valgus_rate_pct, 1),
        lr_asymmetry_deg=lr_asymmetry_deg,
        pain_vas_start=pain_vas_start,
        pain_vas_current=pain_vas_current,
        fault_breakdown=fault_breakdown,
        trend_7d=trend_7d,
        recent_sessions=recent_sessions,
        prescriptions=[prescription_row_to_schema(p) for p in prescription_rows],
        safety_disclaimer=SAFETY_DISCLAIMER_FULL,
    )
