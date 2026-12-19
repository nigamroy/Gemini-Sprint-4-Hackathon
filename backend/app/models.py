"""Async SQLAlchemy ORM models for PhysioMirror.

Stores strictly structured numeric telemetry and clinician prescriptions.
Zero video, photo, audio, or raw landmark columns exist anywhere in the schema.
"""

from __future__ import annotations

from datetime import datetime, timezone

from sqlalchemy import (
    Boolean,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship


def utc_now() -> datetime:
    """Return timezone-aware UTC timestamp."""
    return datetime.now(timezone.utc)


class Base(DeclarativeBase):
    """Declarative base for PhysioMirror ORM models."""


class Patient(Base):
    """Recovering orthopedic patient profile (minimal display alias & rehab phase)."""

    __tablename__ = "patients"

    patient_id: Mapped[str] = mapped_column(String(64), primary_key=True)
    display_name: Mapped[str] = mapped_column(String(120), nullable=False)
    age: Mapped[int] = mapped_column(Integer, nullable=False)
    rehab_phase_label: Mapped[str] = mapped_column(String(100), nullable=False)
    clinician_name: Mapped[str] = mapped_column(String(120), nullable=False)
    primary_protocol_id: Mapped[str] = mapped_column(String(64), nullable=False, default="mini_box_squat")
    preferred_language: Mapped[str] = mapped_column(String(8), nullable=False, default="hi")
    baseline_week_peak_rom_deg: Mapped[float] = mapped_column(Float, nullable=False, default=76.3)
    baseline_week_valgus_rate_pct: Mapped[float] = mapped_column(Float, nullable=False, default=28.0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=utc_now)

    prescriptions: Mapped[list["ClinicianPrescription"]] = relationship(
        back_populates="patient",
        cascade="all, delete-orphan",
    )
    sessions: Mapped[list["SessionTelemetry"]] = relationship(
        back_populates="patient",
        cascade="all, delete-orphan",
    )


class ClinicianPrescription(Base):
    """Clinician-authored protocol prescription & Safe ROM Ceiling."""

    __tablename__ = "clinician_prescriptions"
    __table_args__ = (
        UniqueConstraint("patient_id", "protocol_id", name="uq_patient_protocol_prescription"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    patient_id: Mapped[str] = mapped_column(
        String(64),
        ForeignKey("patients.patient_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    protocol_id: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    rehab_phase_label: Mapped[str] = mapped_column(String(100), nullable=False)
    target_reps: Mapped[int] = mapped_column(Integer, nullable=False)
    target_sets: Mapped[int] = mapped_column(Integer, nullable=False)
    target_rom_min_deg: Mapped[float] = mapped_column(Float, nullable=False)
    target_rom_max_deg: Mapped[float] = mapped_column(Float, nullable=False)
    safe_rom_ceiling_deg: Mapped[float] = mapped_column(Float, nullable=False)
    hold_duration_sec: Mapped[float] = mapped_column(Float, nullable=False)
    clinician_note: Mapped[str] = mapped_column(Text, nullable=False, default="")
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        default=utc_now,
        onupdate=utc_now,
    )

    patient: Mapped[Patient] = relationship(back_populates="prescriptions")


class SessionTelemetry(Base):
    """Structured numerical summary of one completed or aborted physiotherapy session."""

    __tablename__ = "session_telemetry"

    session_id: Mapped[str] = mapped_column(String(64), primary_key=True)
    patient_id: Mapped[str] = mapped_column(
        String(64),
        ForeignKey("patients.patient_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    protocol_id: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    completed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    duration_sec: Mapped[int] = mapped_column(Integer, nullable=False)
    language_code: Mapped[str] = mapped_column(String(8), nullable=False, default="en")
    imu_pitch_deg: Mapped[float] = mapped_column(Float, nullable=False)
    imu_roll_deg: Mapped[float] = mapped_column(Float, nullable=False)
    clean_reps: Mapped[int] = mapped_column(Integer, nullable=False)
    compensated_reps: Mapped[int] = mapped_column(Integer, nullable=False)
    target_reps: Mapped[int] = mapped_column(Integer, nullable=False)
    peak_rom_deg: Mapped[float] = mapped_column(Float, nullable=False)
    avg_hold_sec: Mapped[float] = mapped_column(Float, nullable=False)
    lr_asymmetry_deg: Mapped[float] = mapped_column(Float, nullable=False)
    pain_vas_before: Mapped[int] = mapped_column(Integer, nullable=False)
    pain_vas_after: Mapped[int] = mapped_column(Integer, nullable=False)
    aborted: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    abort_reason: Mapped[str | None] = mapped_column(String(120), nullable=True)

    fault_pain_rom_limit: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    fault_primary_alignment: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    fault_postural_compensation: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    fault_fast_drop: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    occlusion_pause_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    offline_recorded: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)

    patient: Mapped[Patient] = relationship(back_populates="sessions")
