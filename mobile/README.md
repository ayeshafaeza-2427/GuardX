# GuardX Mobile Integration (Flutter / ResQ AI)

> **Important Workspace Note**  
> During Phase 1 inspection of `c:\Users\Admin\Downloads\stitch_guardx_safety_ecosystem`, no existing Flutter / ResQ AI repository (`pubspec.yaml`, `lib/*.dart`, etc.) was found inside the workspace. Therefore, no existing mobile code was modified or deleted.

## How to Connect Your Existing Flutter App (ResQ AI → GuardX)

1. Copy your existing Flutter repository into this `mobile/` directory (preserving `lib/`, `android/`, `ios/`, `test/`, and `pubspec.yaml`).
2. Update the backend base URL configuration to target the GuardX FastAPI backend:
   - Local Android emulator: `http://10.0.2.2:8000/api/v1`
   - Local iOS simulator / desktop: `http://127.0.0.1:8000/api/v1`
   - WebSocket endpoint: `ws://<host>:8000/api/v1/ws/safety/{user_id}`
3. Apply the GuardX Design System tokens from `../stitch_guardx_safety_ecosystem/guardx_design_system.md`:
   - Electric Cyan `#00E5FF`, Midnight Navy `#0A1128`, Surface Dark `#0D1516`, Safe `#059669`, Caution `#F59E0B`, Emergency `#DC2626`.
   - Fonts: `Plus Jakarta Sans`, `Rubik`, `Spline Sans Mono`.
4. Existing Flutter business logic (SMS fallback, offline queue, GPS telemetry, shake detection, trusted contacts, safety check-ins, evidence capture) maps directly onto the backend API modules in `../backend/app/api/v1/`.

## Expected API Parity Matrix

| Mobile Service | GuardX Backend Router |
|---|---|
| Auth / Session | `/api/v1/auth` |
| SOS Trigger / Cancellation / Sync | `/api/v1/sos` |
| SMS Fallback & Offline Queue Sync | `/api/v1/sos/sync` |
| Live GPS / Breadcrumbs | `/api/v1/locations`, `/api/v1/journeys` |
| SafeRoute Comparison | `/api/v1/routes` |
| Safety Circle / Contacts | `/api/v1/contacts`, `/api/v1/circles` |
| Check-Ins | `/api/v1/check-ins` |
| AI Risk Score & Digital Twin | `/api/v1/risk`, `/api/v1/digital-twin` |
| GuardX Copilot | `/api/v1/copilot` |
| Evidence Vault | `/api/v1/evidence` |
| Medical Profile & QR | `/api/v1/users/me/medical` |
| Community Incidents & Alerts | `/api/v1/incidents`, `/api/v1/alerts` |
