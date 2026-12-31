# GuardX — System Architecture & Database Schema

## 1. High-Level Architecture

```
GuardX/
├── stitch_guardx_safety_ecosystem/   # Original Google Stitch export (preserved untouched)
├── frontend/                         # Next.js (App Router) + TypeScript + Tailwind CSS + PWA
│   └── src/
│       ├── app/                      # All 21+ routes
│       ├── components/               # Reusable layout, charts, map canvas, SOS, UI primitives
│       ├── hooks/                    # Theme, SOS hold, auth state, online/offline status
│       ├── lib/                      # API client, utilities, validation, constants
│       ├── services/                 # Mock + real API service modules (toggle via NEXT_PUBLIC_USE_MOCK_API)
│       └── types/                    # Shared TypeScript contracts aligned with backend Pydantic schemas
├── backend/                          # FastAPI + SQLAlchemy 2.x + Alembic + WebSockets
│   ├── app/
│   │   ├── ai/                       # Modular AI service layer (Groq/Gemini adapter + explainable fallback)
│   │   ├── api/v1/                   # Versioned REST & WebSocket routers (21 domain modules)
│   │   ├── core/                     # Config, security, logging, exceptions, deps, database
│   │   ├── models/                   # SQLAlchemy relational + geospatial-ready ORM models
│   │   ├── repositories/             # Data access layer
│   │   ├── schemas/                  # Pydantic v2 request/response contracts
│   │   ├── services/                 # Business logic services
│   │   └── main.py                   # App factory, CORS, lifespan, error handlers, health check
│   ├── migrations/                   # Alembic migration environment + initial schema revision
│   └── tests/                        # Pytest suite (health, auth, SOS, routes, AI, DB schema)
├── mobile/                           # Flutter integration guide & placeholder (no existing Flutter app in workspace)
├── docs/                             # Inventory, architecture, database schema, progress log
├── .env.example                      # Consolidated environment variable template
└── README.md                         # Project overview & local startup guide
```

## 2. Database Entities (PostgreSQL + PostGIS Target, SQLite Local Dev Fallback)

All tables use UUID string primary keys (compatible with both PostgreSQL `UUID` and SQLite), timezone-aware `created_at` / `updated_at` timestamps, proper foreign keys, and indexes on lookup/geospatial columns. When running against PostgreSQL with PostGIS, `latitude`/`longitude` columns are paired with a PostGIS migration script (`GEOGRAPHY(POINT, 4326)`) and GiST spatial indexes.

### Complete 28-Entity Relational Schema
1. `roles` — Role definitions (`user`, `guardian`, `responder`, `admin`)
2. `permissions` — Granular permission scopes
3. `role_permissions` — Many-to-many join
4. `users` — Account credentials (hashed password), verification, role FK
5. `profiles` — Display name, phone, preferred language, safety mode, avatar
6. `safety_preferences` — SOS triggers (hold/voice/shake/silent), discreet PIN, accessibility, theme
7. `medical_profiles` — Encrypted/sensitive medical fields (blood type, allergies, conditions, medications, emergency notes)
8. `consent_records` — Explicit versioned user consent for location sharing, medical sharing, AI telemetry, evidence recording
9. `emergency_contacts` — Trusted contacts, priority order, notification channels, verification status
10. `safety_circles` — Named circles/family groups with owner FK
11. `circle_members` — Member memberships, role within circle, live location permission
12. `location_sharing_permissions` — Scoped temporary or persistent location sharing links with expiry
13. `guardians` — Verified Community Guardian profiles, KYC status, availability, operating radius
14. `emergency_events` — SOS events (mode, simulated flag, status, coordinates, resolution notes)
15. `emergency_notifications` — Per-channel delivery records (`pending`, `sent`, `delivered`, `failed`, `acknowledged`)
16. `emergency_acknowledgments` — Explicit human/guardian/responder acknowledgments
17. `response_assignments` — Assigned responder units, ETA, status
18. `routes` — Planned/cached safe route alternatives with safety score breakdown
19. `journeys` — Active/completed monitored journeys linked to a route
20. `journey_locations` — Time-series breadcrumb points for journeys
21. `check_ins` — Scheduled/recurring safety check-ins, grace period, escalation state
22. `safety_resources` — Hospitals, police stations, 24/7 transit hubs, shelters
23. `risk_assessments` — Explainable AI safety score snapshots, factor weights, confidence, data freshness
24. `community_incidents` — User-submitted safety hazards, verification count, moderation status
25. `evidence_records` — Cryptographically hashed evidence metadata (audio/photo/telemetry references)
26. `disaster_alerts` — Regional advisories, severity, affected area, source
27. `ai_conversations` — GuardX Copilot sessions
28. `ai_messages` — User/assistant turns with explanation metadata and disclaimers
29. `audit_logs` — Security & governance audit trail for sensitive reads/writes/moderation

## 3. API Versioning & Switching Contract

- Base prefix: `/api/v1`
- WebSocket prefix: `/api/v1/ws`
- Frontend env toggle: `NEXT_PUBLIC_USE_MOCK_API=true|false`
- All frontend services implement the same typed async interface regardless of whether data comes from `mockStore` (clearly flagged `source: "mock"`) or the live FastAPI backend.

## 4. Safety & Privacy Design Principles

- Simulated SOS / drill events are strictly tagged `is_simulated = true` and visibly badged in both API responses and UI.
- Alert states strictly distinguish `pending`, `sent`, `acknowledged`, `failed`, and `resolved`.
- AI Safety Score always exposes `confidence`, `updated_at`, `factors[]`, and `disclaimer`.
- Sensitive endpoints (medical profile, evidence, admin, responder) require role checks and consent verification (enforced via RBAC dependency hooks ready for Phase 2 full JWT enforcement).
