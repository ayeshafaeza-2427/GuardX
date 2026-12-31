from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.ai.provider import ai_provider
from app.core.database import get_db
from app.core.security import get_current_user
from app.models.entities import AIConversation, AIMessage, User
from app.services.risk_engine import calculate_dynamic_risk_score

router = APIRouter(prefix="/copilot", tags=["GuardX Copilot AI"])


class CopilotChatBody(BaseModel):
    message: str = Field(..., min_length=1, max_length=2000)
    language: str = Field(default="en", pattern="^(en|hi|te|ur)$")
    conversation_id: str | None = None
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)


def _serialize_msg(m: AIMessage) -> dict:
    return {
        "id": m.id,
        "conversation_id": m.conversation_id,
        "sender": m.sender,
        "content": m.content,
        "provider": m.provider,
        "metadata": m.metadata_json,
        "created_at": m.created_at.isoformat(),
    }


@router.get("/conversations")
async def list_conversations(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = list(
        db.scalars(
            select(AIConversation)
            .where(AIConversation.user_id == user.id)
            .order_by(AIConversation.updated_at.desc())
            .limit(30)
        ).all()
    )
    return [
        {
            "id": c.id,
            "title": c.title,
            "language": c.language,
            "created_at": c.created_at.isoformat(),
            "updated_at": c.updated_at.isoformat(),
        }
        for c in rows
    ]


@router.get("/conversations/{conversation_id}/messages")
async def list_conversation_messages(
    conversation_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    conv = db.get(AIConversation, conversation_id)
    if conv is None or conv.user_id != user.id:
        raise HTTPException(status_code=404, detail="Conversation not found.")
    msgs = list(
        db.scalars(
            select(AIMessage)
            .where(AIMessage.conversation_id == conv.id)
            .order_by(AIMessage.created_at.asc())
        ).all()
    )
    return [_serialize_msg(m) for m in msgs]


@router.delete("/conversations/{conversation_id}")
async def delete_conversation(
    conversation_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    conv = db.get(AIConversation, conversation_id)
    if conv is None or conv.user_id != user.id:
        raise HTTPException(status_code=404, detail="Conversation not found.")
    db.delete(conv)
    db.commit()
    return {"status": "deleted", "id": conversation_id}


@router.post("/chat", status_code=status.HTTP_200_OK)
async def copilot_chat(
    body: CopilotChatBody,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    conv: AIConversation | None = None
    if body.conversation_id:
        conv = db.get(AIConversation, body.conversation_id)
        if conv is None or conv.user_id != user.id:
            raise HTTPException(status_code=404, detail="Conversation not found.")
    if conv is None:
        title = body.message.strip()[:56] or "GuardX Copilot Session"
        conv = AIConversation(user_id=user.id, title=title, language=body.language)
        db.add(conv)
        db.flush()

    prev_msgs = list(
        db.scalars(
            select(AIMessage)
            .where(AIMessage.conversation_id == conv.id)
            .order_by(AIMessage.created_at.asc())
        ).all()
    )

    user_msg = AIMessage(
        conversation_id=conv.id,
        sender="user",
        content=body.message.strip(),
        provider="user",
        metadata_json={"language": body.language},
    )
    db.add(user_msg)
    db.flush()

    risk = calculate_dynamic_risk_score(db, user=user, latitude=body.latitude, longitude=body.longitude)
    context_summary = (
        f"Estimated safety score: {risk['score']}/100 ({risk['risk_level']}), "
        f"nearby unresolved reports: {risk['nearby_incident_count']}, data mode: {risk['data_mode']}."
    )
    reply = await ai_provider.generate_safety_reply(
        body.message.strip(),
        language=body.language,
        context_summary=context_summary,
        history=[{"sender": m.sender, "content": m.content} for m in prev_msgs],
    )

    ai_msg = AIMessage(
        conversation_id=conv.id,
        sender="assistant",
        content=reply.content,
        provider=reply.provider,
        metadata_json={
            "model": reply.model,
            "used_fallback": reply.used_fallback,
            "confidence_note": reply.confidence_note,
            "disclaimer": reply.disclaimer,
            "language": body.language,
        },
    )
    db.add(ai_msg)
    db.commit()
    db.refresh(ai_msg)

    return {
        "conversation_id": conv.id,
        "user_message": _serialize_msg(user_msg),
        "assistant_message": _serialize_msg(ai_msg),
        "provider": reply.provider,
        "used_fallback": reply.used_fallback,
        "disclaimer": reply.disclaimer,
    }
