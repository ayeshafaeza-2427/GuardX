# GuardX — Intelligence that protects.

Full-stack personal safety, situational awareness, and emergency preparedness ecosystem combining a **Flutter mobile app**, **Next.js web application**, and **FastAPI backend** with **Gemini AI Copilot**, encrypted evidence storage, live geocoding/weather, and consent-based location sharing.

> **Important Safety Notice:** GuardX is a personal safety support platform and is **not** a replacement for official emergency services (e.g., `112` / `911`). Always call local emergency services directly for immediate life-safety danger.

---

## Architecture Overview

```text
GuardX/
├── backend/                          # FastAPI + SQLAlchemy 2.x + Alembic + Fernet + Worker
│   ├── app/
│   │   ├── ai/provider.py            # Gemini AI provider with retries, diagnostics & fallback
│   │   ├── api/v1/routers/           # REST routers & WebSocket endpoint
│   │   ├── core/                     # Settings, DB, crypto, security, rate limit, logging
│   │   ├── models/                   # 39 SQLAlchemy ORM tables (PostGIS-ready)
│   │   ├── schemas/                  # Pydantic v2 schemas
│   │   └── services/                 # Risk engine, notifications, queue, WebSocket manager
│   ├── migrations/                   # Alembic schema migrations (0001–0006)
│   └── tests/                        # Backend pytest suite (50 tests)
├── frontend/                         # Next.js 15 + React 19 + TypeScript + Tailwind CSS
│   └── src/                          # 26 routes (Dashboard, Copilot, SOS, Map, Vault, Admin...)
├── mobile/                           # Flutter 3 + Riverpod + GoRouter + Material 3
│   ├── lib/                          # Screens, widgets, services, providers, models
│   ├── android/                      # Android configuration (Play Protect safe permissions)
│   └── test/                         # Flutter widget & unit tests (11 tests)
├── docs/                             # API ref, architecture, deployment, demo & progress docs
├── stitch_guardx_safety_ecosystem/   # Original Google Stitch design reference export
├── docker-compose.yml                # PostgreSQL/PostGIS + FastAPI API + Background Worker
├── render.yaml                       # Render deployment blueprint (API + Worker)
└── .env.example                      # Sanitized environment configuration template
```

## Technology Stack

- **Mobile:** Flutter 3, Dart, Riverpod, GoRouter, Dio, Geolocator, Camera, Battery Plus, Flutter Secure Storage, Google Fonts
- **Web:** Next.js 15, React 19, TypeScript, Tailwind CSS, Lucide Icons, Recharts
- **Backend:** Python 3.11+, FastAPI, SQLAlchemy 2.x, Alembic, Pydantic v2, httpx, PyJWT, Cryptography (Fernet), Pytest
- **Database:** SQLite for local development (`guardx_dev.db`), PostgreSQL + PostGIS ready for production
- **AI & External Services:**
  - **Google Gemini (`gemini-3.5-flash-lite`)** via REST API (`x-goog-api-key` header) with bounded exponential-backoff retries, error categorization, secret redaction, and deterministic offline fallback
  - **OpenStreetMap Nominatim** geocoding (no API key required)
  - **Open-Meteo** live weather advisories (no API key required)
  - Optional **Groq**, **Twilio** (SMS/OTP), and **SMTP** (email/password recovery)

---

## Key Features

- **Authentication & Accounts:** Registration, login, JWT access/refresh rotation, session listing & revocation, profile editing, password recovery flow, phone OTP endpoints, and GDPR self-service account deletion (`DELETE /api/v1/users/me`).
- **GuardX AI Copilot:** Live Gemini responses (`gemini-3.5-flash-lite`), 4-language support (`EN`, `HI`, `TE`, `UR`), persistent conversation history, follow-up turns, conversation deletion, automatic bounded retry on transient `HTTP 503`, retry UI on failure, and honest offline fallback guidance.
- **Emergency SOS & Guardian Circle:** Protected 2s hold-to-activate / 3s cancel countdown, direct `112` dialer shortcut, opt-in video evidence recording, offline queue & sync, account-based Guardian Circle in-app alerts, Messages composer handoff (`ACTION_SENDTO`, zero `SEND_SMS` permission), and structured incident report export.
- **Location & Navigation:** Consent-gated live location sharing with expiring links, manual GPS pings, instant revocation (`HTTP 410 Gone`), Journey Tracking with ETA & deviation detection, Safety Check-Ins with grace periods, and SafeRoute corridor comparison backed by live Nominatim geocoding.
- **Encrypted Evidence Vault:** Owner-only file uploads (up to 25 MB, including photos, audio, video, PDF, text, JSON), Fernet encryption at rest, SHA-256 integrity hashes, authenticated download, and permanent deletion.
- **Preparedness & Safety Tools:** Offline-ready Emergency Guides (`/api/v1/ai/emergency-guide`), Community Hazard Reports with multi-user verification, Emergency Medical Profile, Safety Digital Twin, Weather & Disaster Advisories, Safety Analytics, Fake Incoming Call utility, and Admin/Responder web views.

---

## Local Setup

### 1. Environment Variables
Copy `.env.example` to `backend/.env` and configure values locally (never commit real secrets):
```powershell
Copy-Item .env.example backend\.env
```
Key backend settings:
- `AI_PROVIDER=gemini`
- `GEMINI_API_KEY=<your-gemini-api-key>`
- `GEMINI_MODEL_NAME=gemini-3.5-flash-lite`
- `AI_TIMEOUT_SECONDS=25.0`
- `AI_MAX_RETRIES=2`
- `AI_RETRY_BASE_SECONDS=0.5`

Create `frontend/.env.local` for the web app:
```env
NEXT_PUBLIC_API_BASE_URL=http://127.0.0.1:8000/api/v1
NEXT_PUBLIC_WS_BASE_URL=ws://127.0.0.1:8000/api/v1/ws
NEXT_PUBLIC_USE_MOCK_API=false
NEXT_PUBLIC_DEMO_MODE_BANNER=false
```

### 2. Backend API (Terminal 1)
```powershell
cd backend
.\.venv\Scripts\alembic.exe upgrade head
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```
- API Health: `http://127.0.0.1:8000/health` (and `/api/v1/health`)
- Swagger Docs: `http://127.0.0.1:8000/docs`

### 3. Optional Background Worker (Terminal 2)
```powershell
cd backend
.\.venv\Scripts\python.exe -m app.worker
```

### 4. Web Frontend (Terminal 3)
```powershell
cd frontend
npm install
npm run dev
```
- Web App: `http://localhost:3000`

### 5. Flutter Mobile App
```powershell
cd mobile
flutter pub get
# Android emulator (uses default http://10.0.2.2:8000/api/v1):
flutter run
# Physical Android device on the same Wi-Fi:
flutter build apk --debug --dart-define=GUARDX_API_URL=http://<PC-LAN-IP>:8000/api/v1
```

---

## Automated Tests

```powershell
# Backend
cd backend
.\.venv\Scripts\python.exe -m pytest -v

# Web frontend
cd frontend
npm run typecheck
node --test src/lib/utils.test.mjs
npm run build

# Flutter mobile
cd mobile
flutter analyze
flutter test
```

## Documentation Index
- [API Reference](docs/API_REFERENCE.md)
- [Architecture & Database Schema](docs/ARCHITECTURE_AND_DB.md)
- [Deployment, Backup & Restore Guide](docs/DEPLOYMENT_GUIDE.md)
- [Testing & Demo Guide](docs/TESTING_AND_DEMO_GUIDE.md)
- [Stitch Screen Inventory](docs/SCREEN_INVENTORY.md)
- [Flutter Mobile Setup](mobile/README.md)

## Honest Limitations & Privacy Principles
- External SMS/OTP (Twilio) and Email/Password Reset (SMTP) require credentials in `backend/.env`; otherwise `NOTIFICATION_PROVIDER=simulated` is reported explicitly.
- GuardX never fabricates 911/112 dispatch or SMS/push delivery.
- Map views on mobile and web currently render schematic previews (no live street map tiles yet); SafeRoute uses live Nominatim geocoding with heuristic safety estimates.
- SQLite is used for local development; PostgreSQL + PostGIS and a dedicated `EVIDENCE_ENCRYPTION_KEY` are recommended for production deployments.
- All API keys, secrets, databases, and encrypted evidence files are excluded from version control.
