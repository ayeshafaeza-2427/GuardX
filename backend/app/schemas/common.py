from __future__ import annotations

from datetime import datetime, timezone
from typing import Any, Generic, TypeVar

from pydantic import BaseModel, Field

T = TypeVar("T")


class ApiMeta(BaseModel):
    source: str = "phase2-live"
    simulated: bool = False
    timestamp: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    disclaimer: str | None = None


class Envelope(BaseModel, Generic[T]):
    data: T
    meta: ApiMeta = Field(default_factory=ApiMeta)


class HealthResponse(BaseModel):
    status: str = "ok"
    app: str
    tagline: str
    version: str
    environment: str
    database: str
    database_dialect: str = "sqlite"
    postgis_enabled: bool = False
    notification_provider: str = "simulated"
    tables_registered: int
    ai_provider: str
    ai_model: str | None = None
    ai_provider_configured: bool = False
    ai_status: str = "fallback"
    timestamp: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))


class ModuleStatusResponse(BaseModel):
    module: str
    status: str
    phase_ready: str
    summary: str
    payload: dict[str, Any] = Field(default_factory=dict)
