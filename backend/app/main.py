from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text

import app.models  # noqa: F401 — ensure all 29 ORM tables are registered on Base.metadata
from app.ai.provider import ai_provider
from app.api.v1.router import api_v1_router
from app.core.config import get_settings
from app.core.database import Base, engine
from app.core.exceptions import register_exception_handlers
from app.core.logging import logger
from app.schemas.common import HealthResponse

settings = get_settings()


@asynccontextmanager
async def lifespan(_app: FastAPI):
    logger.info("Starting %s %s (%s)", settings.APP_NAME, settings.APP_VERSION, settings.GUARDX_ENV)
    Base.metadata.create_all(bind=engine)
    # Optional env-based admin bootstrap (never hardcodes credentials)
    if settings.BOOTSTRAP_ADMIN_EMAIL and settings.BOOTSTRAP_ADMIN_PASSWORD:
        from sqlalchemy import select
        from app.core.database import SessionLocal
        from app.core.security import hash_password
        from app.models.entities import Profile, Role, User

        with SessionLocal() as db:
            admin_role = db.scalar(select(Role).where(Role.name == "admin"))
            if admin_role is None:
                admin_role = Role(name="admin", description="GuardX Administrator")
                db.add(admin_role)
                db.flush()
            existing = db.scalar(select(User).where(User.email == settings.BOOTSTRAP_ADMIN_EMAIL.strip().lower()))
            if existing is None:
                admin_user = User(
                    email=settings.BOOTSTRAP_ADMIN_EMAIL.strip().lower(),
                    password_hash=hash_password(settings.BOOTSTRAP_ADMIN_PASSWORD),
                    is_active=True,
                    is_verified=True,
                    role_id=admin_role.id,
                )
                db.add(admin_user)
                db.flush()
                db.add(Profile(user_id=admin_user.id, full_name="GuardX Admin"))
                db.commit()
                logger.info("Bootstrapped admin user from environment variables.")
    logger.info("Database metadata initialized (%d tables registered).", len(Base.metadata.tables))
    yield
    logger.info("Shutting down %s", settings.APP_NAME)


def create_app() -> FastAPI:
    application = FastAPI(
        title=f"{settings.APP_NAME} API",
        description=(
            f"{settings.APP_TAGLINE} — Phase 1 Backend Foundation. "
            "Includes versioned REST routers for all 21 domains, WebSocket foundation, "
            "29-entity SQLAlchemy relational schema (PostGIS-ready), and modular AI service layer."
        ),
        version=settings.APP_VERSION,
        lifespan=lifespan,
        docs_url="/docs",
        redoc_url="/redoc",
    )

    application.add_middleware(
        CORSMiddleware,
        allow_origins=settings.CORS_ORIGINS,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @application.middleware("http")
    async def security_headers_middleware(request, call_next):
        import time

        started = time.perf_counter()
        client_ip = request.client.host if request.client else "unknown"
        logger.info("REQ -> %s %s from %s", request.method, request.url.path, client_ip)
        response = await call_next(request)
        elapsed_ms = (time.perf_counter() - started) * 1000.0
        logger.info(
            "RES <- %s %s from %s status=%d (%.1fms)",
            request.method,
            request.url.path,
            client_ip,
            response.status_code,
            elapsed_ms,
        )
        response.headers.setdefault("X-Content-Type-Options", "nosniff")
        response.headers.setdefault("X-Frame-Options", "DENY")
        response.headers.setdefault("Referrer-Policy", "strict-origin-when-cross-origin")
        return response

    register_exception_handlers(application)

    def _health() -> HealthResponse:
        db_status = "ok"
        try:
            with engine.connect() as conn:
                conn.execute(text("SELECT 1"))
        except Exception as exc:
            logger.error("Database health check failed: %s", exc)
            db_status = "error"
        ai_health = ai_provider.status_summary()
        return HealthResponse(
            status="ok" if db_status == "ok" else "degraded",
            app=settings.APP_NAME,
            tagline=settings.APP_TAGLINE,
            version=settings.APP_VERSION,
            environment=settings.GUARDX_ENV,
            database=db_status,
            database_dialect=engine.dialect.name,
            postgis_enabled=bool(settings.ENABLE_POSTGIS and engine.dialect.name == "postgresql"),
            notification_provider=settings.NOTIFICATION_PROVIDER,
            tables_registered=len(Base.metadata.tables),
            ai_provider=ai_health["configured_provider"],
            ai_model=ai_health["model"],
            ai_provider_configured=ai_health["key_configured"],
            ai_status=ai_health["status"],
        )

    @application.get("/health", response_model=HealthResponse, tags=["Health"])
    async def root_health() -> HealthResponse:
        return _health()

    @application.get(f"{settings.API_V1_PREFIX}/health", response_model=HealthResponse, tags=["Health"])
    async def api_health() -> HealthResponse:
        return _health()

    @application.get("/", tags=["Health"])
    async def root() -> dict:
        return {
            "app": settings.APP_NAME,
            "tagline": settings.APP_TAGLINE,
            "phase": "Phase 1 Foundation",
            "docs": "/docs",
            "health": f"{settings.API_V1_PREFIX}/health",
        }

    application.include_router(api_v1_router, prefix=settings.API_V1_PREFIX)
    return application


app = create_app()
