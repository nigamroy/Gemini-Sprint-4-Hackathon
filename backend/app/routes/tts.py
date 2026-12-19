"""Studio-grade neural Indian TTS route (100% free via edge-tts, RAM-cached).

Receives ONLY short coaching cue text (<= 280 chars) — zero patient/video data.
Falls back cleanly on client to offline browser/device TTS whenever offline.
"""

from __future__ import annotations

from collections import OrderedDict
import re

import edge_tts
from fastapi import APIRouter, HTTPException, Query
from fastapi.responses import Response

router = APIRouter(prefix="/api/v1/tts", tags=["voice"])

VOICE_MAP: dict[str, str] = {
    "en": "en-IN-NeerjaNeural",
    "hi": "hi-IN-SwaraNeural",
    "ta": "ta-IN-PallaviNeural",
    "te": "te-IN-ShrutiNeural",
    "kn": "kn-IN-SapnaNeural",
}

_MAX_CACHE_ITEMS = 256
_audio_cache: OrderedDict[tuple[str, str], bytes] = OrderedDict()


def _clean_for_natural_speech(raw: str) -> str:
    text = raw.replace(" — ", ", ").replace("—", ", ").replace(" · ", ", ").replace(" | ", ", ")
    return re.sub(r"\s+", " ", text).strip()


@router.get("/speak")
async def synthesize_natural_speech(
    text: str = Query(..., min_length=1, max_length=280),
    lang: str = Query(default="en", min_length=2, max_length=5),
) -> Response:
    """Synthesize smooth neural Indian speech MP3 with in-memory LRU cache."""
    code = lang.lower().split("-")[0]
    voice = VOICE_MAP.get(code, VOICE_MAP["en"])
    cleaned = _clean_for_natural_speech(text)
    if not cleaned:
        raise HTTPException(status_code=422, detail="Text cannot be empty.")

    cache_key = (voice, cleaned)
    cached = _audio_cache.get(cache_key)
    if cached is not None:
        _audio_cache.move_to_end(cache_key)
        return Response(
            content=cached,
            media_type="audio/mpeg",
            headers={"Cache-Control": "public, max-age=86400"},
        )

    try:
        comm = edge_tts.Communicate(cleaned, voice, rate="-2%")
        chunks: list[bytes] = []
        async for chunk in comm.stream():
            if chunk["type"] == "audio":
                chunks.append(chunk["data"])
        audio_bytes = b"".join(chunks)
    except Exception as exc:
        raise HTTPException(
            status_code=503,
            detail=f"Neural TTS temporarily unavailable; client should use offline TTS. ({exc})",
        ) from exc

    if not audio_bytes:
        raise HTTPException(status_code=503, detail="Empty audio stream from TTS.")

    _audio_cache[cache_key] = audio_bytes
    if len(_audio_cache) > _MAX_CACHE_ITEMS:
        _audio_cache.popitem(last=False)

    return Response(
        content=audio_bytes,
        media_type="audio/mpeg",
        headers={"Cache-Control": "public, max-age=86400"},
    )
