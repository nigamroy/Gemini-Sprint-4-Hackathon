"""Patient progress and <=12 KB SVG WhatsApp Doctor Card routes."""

from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.db import get_db
from app.schemas import PatientProgressResponse
from app.services.doctor_card_svg import render_doctor_card_svg
from app.services.progress import build_patient_progress

router = APIRouter(prefix="/api/v1/patients", tags=["patients"])


@router.get("/{patient_id}/progress", response_model=PatientProgressResponse)
async def get_patient_progress(
    patient_id: str,
    db: AsyncSession = Depends(get_db),
) -> PatientProgressResponse:
    """Return live aggregated 7-day progress, trends, and prescriptions."""
    progress = await build_patient_progress(db=db, patient_id=patient_id)
    if progress is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Patient '{patient_id}' not found.",
        )
    return progress


@router.get("/{patient_id}/doctor-card.svg")
async def get_doctor_card_svg(
    patient_id: str,
    db: AsyncSession = Depends(get_db),
) -> Response:
    """Return a crisp, self-contained <=12 KB SVG WhatsApp Doctor Card (zero imagery)."""
    progress = await build_patient_progress(db=db, patient_id=patient_id)
    if progress is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Patient '{patient_id}' not found.",
        )

    svg_markup = render_doctor_card_svg(progress)
    svg_bytes = svg_markup.encode("utf-8")
    return Response(
        content=svg_bytes,
        media_type="image/svg+xml; charset=utf-8",
        headers={
            "Cache-Control": "no-store",
            "X-PhysioMirror-Zero-Video": "true",
            "X-PhysioMirror-Card-Bytes": str(len(svg_bytes)),
        },
    )
