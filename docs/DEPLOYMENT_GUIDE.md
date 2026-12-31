# GuardX — Deployment, Database Operations & Production Readiness Guide

> **Notice:** No external cloud resources or paid accounts were created during Phase 4. All deployment files (`Dockerfile`, `render.yaml`, `frontend/vercel.json`, `docker-compose.yml`) are ready for you to deploy when approved.

## 1. Generating Required Production Secrets

```bash
# Strong JWT signing secret
python -c "import secrets; print(secrets.token_urlsafe(48))"

# Dedicated Fernet key for Evidence Vault encryption at rest
python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
```

## 2. Database Setup (PostgreSQL + PostGIS)

1. **Supabase / Render Postgres / Docker PostGIS (`docker compose up -d postgres`)**
2. Install PostgreSQL driver in backend production image (`psycopg[binary]>=3.2.0`).
3. Set environment variables:
   - `DATABASE_URL=postgresql+psycopg://<user>:<pass>@<host>:5432/<db>`
   - `ENABLE_POSTGIS=true`
4. Run migrations:
   ```bash
   alembic upgrade head
   ```
   Migrations `0002_phase2_core_backend` and `0003_phase3_advanced_ecosystem` automatically run `CREATE EXTENSION IF NOT EXISTS postgis;`, add `geography(POINT, 4326)` columns, and build GiST spatial indexes on PostgreSQL.

## 3. Database Backup & Restoration

```bash
# Backup (custom compressed format)
pg_dump "$DATABASE_URL" -Fc -f guardx_backup_$(date +%Y%m%d).dump

# Restore
pg_restore --clean --if-exists --no-owner -d "$DATABASE_URL" guardx_backup_YYYYMMDD.dump
```

## 4. Production Deployment Steps

### Web Frontend → Vercel
1. Set Root Directory to `frontend/`.
2. Set `NEXT_PUBLIC_API_BASE_URL=https://<your-api>/api/v1` and `NEXT_PUBLIC_WS_BASE_URL=wss://<your-api>/api/v1/ws`.
3. `frontend/vercel.json` applies security headers automatically.

### Backend API & Background Worker → Render
1. Use `render.yaml` Blueprint (or Docker service from `backend/Dockerfile`).
2. Configure `DATABASE_URL`, `SECRET_KEY`, `EVIDENCE_ENCRYPTION_KEY`, `CORS_ORIGINS`, notification provider credentials (`smtp`/`twilio`/`webhook`), and AI key (`GROQ_API_KEY` or `GEMINI_API_KEY`).
3. Run the worker service (`python -m app.worker`) to evaluate overdue check-ins and drain `notification_queue` with exponential backoff retries.
4. **Evidence Vault Production Storage:** Replace local `./evidence_storage` disk with a mounted persistent encrypted volume or private object storage (S3/R2/Supabase Storage) with zero public buckets.

## 5. Health Check Verification
```bash
curl https://<your-api>/api/v1/health
```
Confirm `status: "ok"`, `database: "ok"`, `database_dialect: "postgresql"`, `postgis_enabled: true`, and `tables_registered: 36`.
