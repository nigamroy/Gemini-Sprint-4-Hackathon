"""Protocol catalog route (`GET /api/v1/protocols`)."""

from __future__ import annotations

from fastapi import APIRouter

from app.protocols_data import (
    EMERGENCY_ABORT_KEYWORDS,
    OCCLUSION_VISIBILITY_THRESHOLD,
    PROTOCOLS,
    VOICE_CUE_MATRIX,
)
from app.schemas import ProtocolCatalogResponse

router = APIRouter(prefix="/api/v1", tags=["protocols"])


@router.get("/protocols", response_model=ProtocolCatalogResponse)
async def list_protocols() -> ProtocolCatalogResponse:
    """Return all 6 locked orthopedic protocols, landmark specs, and 5-language cues."""
    return ProtocolCatalogResponse(
        count=len(PROTOCOLS),
        occlusion_visibility_threshold=OCCLUSION_VISIBILITY_THRESHOLD,
        emergency_abort_keywords=EMERGENCY_ABORT_KEYWORDS,
        protocols=PROTOCOLS,
        voice_cue_matrix=VOICE_CUE_MATRIX,
    )
