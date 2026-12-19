"""Mira Care Assistant non-diagnostic help chat route (`POST /api/v1/assistant/chat`)."""

from __future__ import annotations

from fastapi import APIRouter

from app.schemas import AssistantChatRequest, AssistantChatResponse
from app.services.summary_ai import generate_assistant_reply

router = APIRouter(prefix="/api/v1/assistant", tags=["assistant"])


@router.post("/chat", response_model=AssistantChatResponse)
async def assistant_chat(payload: AssistantChatRequest) -> AssistantChatResponse:
    """Answer setup, clothing, protocol, privacy, and Doctor Card questions safely."""
    return await generate_assistant_reply(payload)
