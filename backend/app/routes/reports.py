"""Multilingual clinical progress summary route (`POST /api/v1/reports/summary`)."""

from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.db import get_db
from app.schemas import ClinicalSummaryRequest, ClinicalSummaryResponse
from app.services.progress import build_patient_progress
from app.services.summary_ai import generate_clinical_summary

router = APIRouter(prefix="/api/v1/reports", tags=["reports"])


@router.post("/summary", response_model=ClinicalSummaryResponse)
async def create_clinical_summary(
    payload: ClinicalSummaryRequest,
    db: AsyncSession = Depends(get_db),
) -> ClinicalSummaryResponse:
    """Generate warm multilingual patient encouragement and concise clinician note."""
    progress = await build_patient_progress(db=db, patient_id=payload.patient_id)
    if progress is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Patient '{payload.patient_id}' not found.",
        )

    return await generate_clinical_summary(
        progress=progress,
        language_code=payload.language_code,
        protocol_id=payload.protocol_id,
    )
