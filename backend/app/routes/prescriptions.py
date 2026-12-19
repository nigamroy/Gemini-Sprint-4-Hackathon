"""Clinician prescription management route (`PATCH /api/v1/patients/{patient_id}/prescriptions/{protocol_id}`)."""

from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.db import get_db
from app.models import ClinicianPrescription, Patient
from app.protocols_data import PROTOCOLS_BY_ID
from app.schemas import (
    ClinicianPrescriptionResponse,
    ClinicianPrescriptionUpdate,
    ProtocolId,
)
from app.services.progress import prescription_row_to_schema

router = APIRouter(prefix="/api/v1/patients", tags=["prescriptions"])


@router.patch(
    "/{patient_id}/prescriptions/{protocol_id}",
    response_model=ClinicianPrescriptionResponse,
)
async def update_prescription(
    patient_id: str,
    protocol_id: ProtocolId,
    payload: ClinicianPrescriptionUpdate,
    db: AsyncSession = Depends(get_db),
) -> ClinicianPrescriptionResponse:
    """Physician updates Safe ROM Ceiling, target reps/sets, hold duration, and note."""
    patient = await db.scalar(select(Patient).where(Patient.patient_id == patient_id))
    if patient is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Patient '{patient_id}' not found.",
        )

    prescription = await db.scalar(
        select(ClinicianPrescription).where(
            ClinicianPrescription.patient_id == patient_id,
            ClinicianPrescription.protocol_id == protocol_id,
        )
    )
    now = datetime.now(timezone.utc)

    if prescription is None:
        default_proto = PROTOCOLS_BY_ID[protocol_id]
        prescription = ClinicianPrescription(
            patient_id=patient_id,
            protocol_id=protocol_id,
            rehab_phase_label=patient.rehab_phase_label,
            target_reps=default_proto["default_target_reps"],
            target_sets=default_proto["default_target_sets"],
            target_rom_min_deg=default_proto["target_rom_min_deg"],
            target_rom_max_deg=default_proto["target_rom_max_deg"],
            safe_rom_ceiling_deg=default_proto["default_safe_rom_ceiling_deg"],
            hold_duration_sec=default_proto["iso_hold_duration_sec"],
            clinician_note="",
            updated_at=now,
        )
        db.add(prescription)

    new_rom_min = (
        payload.target_rom_min_deg
        if payload.target_rom_min_deg is not None
        else prescription.target_rom_min_deg
    )
    new_rom_max = (
        payload.target_rom_max_deg
        if payload.target_rom_max_deg is not None
        else prescription.target_rom_max_deg
    )
    new_ceiling = (
        payload.safe_rom_ceiling_deg
        if payload.safe_rom_ceiling_deg is not None
        else prescription.safe_rom_ceiling_deg
    )

    if new_rom_min > new_rom_max:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="target_rom_min_deg cannot exceed target_rom_max_deg.",
        )
    if new_ceiling < new_rom_max:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="safe_rom_ceiling_deg cannot be lower than target_rom_max_deg.",
        )

    if payload.rehab_phase_label is not None:
        prescription.rehab_phase_label = payload.rehab_phase_label
    if payload.target_reps is not None:
        prescription.target_reps = payload.target_reps
    if payload.target_sets is not None:
        prescription.target_sets = payload.target_sets
    if payload.target_rom_min_deg is not None:
        prescription.target_rom_min_deg = payload.target_rom_min_deg
    if payload.target_rom_max_deg is not None:
        prescription.target_rom_max_deg = payload.target_rom_max_deg
    if payload.safe_rom_ceiling_deg is not None:
        prescription.safe_rom_ceiling_deg = payload.safe_rom_ceiling_deg
    if payload.hold_duration_sec is not None:
        prescription.hold_duration_sec = payload.hold_duration_sec
    if payload.clinician_note is not None:
        prescription.clinician_note = payload.clinician_note

    prescription.updated_at = now
    await db.commit()
    await db.refresh(prescription)

    return prescription_row_to_schema(prescription)
