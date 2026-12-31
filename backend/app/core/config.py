from __future__ import annotations

from functools import lru_cache
from pathlib import Path
from typing import List

from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parents[2]
ENV_FILE_PATH = BACKEND_DIR / ".env"


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=ENV_FILE_PATH, env_file_encoding="utf-8", extra="ignore")

    APP_NAME: str = "GuardX"
    APP_TAGLINE: str = "Intelligence that protects."
    APP_VERSION: str = "4.0.0"
    GUARDX_ENV: str = "development"
    API_V1_PREFIX: str = "/api/v1"

    CORS_ORIGINS: List[str] = ["http://localhost:3000", "http://127.0.0.1:3000"]

    SECRET_KEY: str = "dev-only-change-before-production-guardx"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60
    REFRESH_TOKEN_EXPIRE_DAYS: int = 7

    DATABASE_URL: str = "sqlite:///./guardx_dev.db"
    ENABLE_POSTGIS: bool = False

    # Configurable emergency notification provider:
    # "simulated" | "webhook" | "smtp" | "twilio"
    NOTIFICATION_PROVIDER: str = "simulated"
    ALERT_WEBHOOK_URL: str = ""
    ALERT_WEBHOOK_SECRET: str = ""

    SMTP_HOST: str = ""
    SMTP_PORT: int = 587
    SMTP_USERNAME: str = ""
    SMTP_PASSWORD: str = ""
    SMTP_FROM_EMAIL: str = ""
    SMTP_USE_TLS: bool = True

    TWILIO_ACCOUNT_SID: str = ""
    TWILIO_AUTH_TOKEN: str = ""
    TWILIO_FROM_NUMBER: str = ""

    DEFAULT_LOCATION_SHARE_MINUTES: int = 60
    MAX_LOCATION_SHARE_MINUTES: int = 1440

    # AI Copilot ("fallback" | "groq" | "gemini")
    AI_PROVIDER: str = "fallback"
    GROQ_API_KEY: str = ""
    GEMINI_API_KEY: str = ""
    AI_MODEL_NAME: str = "llama-3.3-70b-versatile"
    GEMINI_MODEL_NAME: str = "gemini-3.5-flash-lite"
    AI_TIMEOUT_SECONDS: float = 25.0
    AI_MAX_RETRIES: int = 2
    AI_RETRY_BASE_SECONDS: float = 0.5

    # Private Evidence Vault + encryption at rest
    EVIDENCE_STORAGE_DIR: str = "./evidence_storage"
    EVIDENCE_ENCRYPTION_KEY: str = ""  # Generate via Fernet.generate_key() for production
    MAX_EVIDENCE_BYTES: int = 25 * 1024 * 1024

    # Free OpenStreetMap geocoding & routing (no API key required)
    NOMINATIM_BASE_URL: str = "https://nominatim.openstreetmap.org"
    OSRM_BASE_URL: str = "https://router.project-osrm.org"

    # Live weather / disaster alerts (Open-Meteo requires no API key)
    WEATHER_PROVIDER: str = "open_meteo"
    OPEN_METEO_BASE_URL: str = "https://api.open-meteo.com/v1/forecast"

    # Background worker settings
    ENABLE_BACKGROUND_WORKER: bool = False
    CHECKIN_WORKER_INTERVAL_SECONDS: int = 60

    # Optional env-based admin bootstrap
    BOOTSTRAP_ADMIN_EMAIL: str = ""
    BOOTSTRAP_ADMIN_PASSWORD: str = ""

    LOG_LEVEL: str = "INFO"


@lru_cache
def get_settings() -> Settings:
    return Settings()
