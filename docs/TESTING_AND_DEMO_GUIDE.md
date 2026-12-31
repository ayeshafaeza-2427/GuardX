# GuardX — Testing Report & Project Demo Guide

## 1. Automated Test Commands

```powershell
# Backend (all 4 phases — migrations + pytest)
cd backend
.\.venv\Scripts\alembic.exe upgrade head
.\.venv\Scripts\python.exe -m pytest -v

# Frontend (unit tests + typecheck + lint + production build)
cd frontend
node --test src/lib/utils.test.mjs
npm run typecheck
npm run lint
npm run build

# Flutter Mobile (run on a machine with Flutter SDK + Android SDK installed)
cd mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define=GUARDX_API_URL=https://<your-api>/api/v1
```

## 2. Recommended Live Demo Flow
1. Open **Web Overview** (`/`) and toggle Dark / Light theme.
2. Open **Auth** (`/auth`) → register a new account (creates real PBKDF2-hashed user + revocable JWT session).
3. Open **Safety Circle** (`/circle`) → add a trusted contact + generate a consent-based expiring location share link (`/share/[token]`).
4. Open **SOS** (`/sos`) → trigger simulated SOS with GPS permission → observe honest `simulated` delivery records → mark Safe & Resolve → verify share link automatically becomes revoked (`410 Gone`).
5. Open **Community Reports** (`/incidents`) → submit a geocoded hazard report.
6. Open **AI Risk & Digital Twin** (`/intelligence`) → see dynamic score drop based on real DB incident → save Digital Twin profile with consent.
7. Open **SafeRoute** (`/journey`) → compare estimated routes scoring against the DB hazard (always displaying the non-guarantee disclaimer).
8. Open **Evidence Vault** (`/evidence`) → upload a file (encrypted at rest via Fernet) → download & delete.
9. Open **GuardX Copilot** (`/copilot`) → send safety/first-aid prompt (shows `FALLBACK` badge cleanly unless Groq/Gemini key is set).
10. Open **Weather & Alerts** (`/alerts`) → inspect live Open-Meteo weather advisory.
11. Open **Analytics** (`/analytics`) → view real DB aggregations across 7/14/30/90 days.
