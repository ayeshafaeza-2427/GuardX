# GuardX — Complete API Reference (`/api/v1`)

Interactive OpenAPI docs: `http://127.0.0.1:8000/docs`

| Domain | Endpoints | Auth |
|---|---|---|
| **Health** | `GET /health`, `GET /api/v1/health` | Public |
| **Auth & Sessions** | `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `POST /auth/logout-all`, `GET /auth/me`, `GET /auth/sessions` | Mixed |
| **Users & Medical** | `GET /users/me`, `PATCH /users/me`, `DELETE /users/me` (GDPR wipe), `GET /users/me/medical`, `PUT /users/me/medical` | Bearer JWT |
| **Contacts** | `GET /contacts`, `POST /contacts`, `GET /contacts/{id}`, `PATCH /contacts/{id}`, `DELETE /contacts/{id}` | Bearer JWT (owner) |
| **SOS Lifecycle** | `POST /sos/activate`, `GET /sos/active`, `GET /sos/history`, `GET /sos/{id}`, `POST /sos/{id}/cancel`, `POST /sos/{id}/resolve`, `POST /sos/{id}/acknowledge` | Bearer JWT (owner) |
| **Live Location** | `POST /locations/share`, `GET /locations/share`, `DELETE /locations/share/{id}`, `POST /locations/ping`, `GET /locations/latest`, `GET /locations/shared/{token}` | JWT / Public expiring token |
| **Safety Reports** | `GET /incidents`, `POST /incidents`, `GET /incidents/{id}`, `PATCH /incidents/{id}`, `POST /incidents/{id}/verify`, `DELETE /incidents/{id}` | Mixed |
| **AI Safety Score** | `GET /risk/current?lat=&lng=` | Optional JWT |
| **Digital Twin** | `GET /digital-twin`, `PUT /digital-twin`, `DELETE /digital-twin`, `GET /digital-twin/timeline` | Bearer JWT |
| **SafeRoute** | `POST /routes/compare`, `GET /routes/compare` | Public |
| **GuardX Copilot** | `GET /copilot/conversations`, `GET /copilot/conversations/{id}/messages`, `DELETE /copilot/conversations/{id}`, `POST /copilot/chat` | Bearer JWT |
| **Evidence Vault** | `GET /evidence`, `POST /evidence/upload`, `GET /evidence/{id}`, `GET /evidence/{id}/download`, `DELETE /evidence/{id}` | Bearer JWT (owner, encrypted at rest) |
| **Family Groups** | `GET /circles/family`, `POST /circles/family`, `POST /circles/family/{id}/invites`, `POST /circles/family/join`, `PATCH /circles/family/{id}/permissions`, `DELETE /circles/family/{id}/members/{uid}` | Bearer JWT |
| **Community Guardian** | `GET /guardians/me`, `POST /guardians/register`, `PATCH /guardians/me/duty`, `GET /guardians/requests`, `POST /guardians/requests`, `POST /guardians/requests/{id}/accept`, `POST /guardians/requests/{id}/status` | Bearer JWT / KYC gated |
| **Safety Check-In** | `GET /check-ins`, `POST /check-ins`, `POST /check-ins/{id}/confirm`, `POST /check-ins/{id}/extend`, `POST /check-ins/evaluate-overdue`, `DELETE /check-ins/{id}` | Bearer JWT |
| **Maps & Resources** | `GET /maps/resources`, `POST /maps/resources` (admin) | Public / Admin |
| **Journeys** | `POST /journeys`, `GET /journeys`, `POST /journeys/{id}/locations`, `POST /journeys/{id}/complete` | Bearer JWT |
| **Weather & Alerts** | `GET /alerts`, `GET /alerts/weather?lat=&lng=` (Open-Meteo) | Public |
| **Analytics** | `GET /analytics/trend?days=14` | Bearer JWT |
| **Notification Queue** | `GET /notifications/queue`, `POST /notifications/queue/run-worker` (admin) | JWT / Admin |
| **Admin (RBAC)** | `GET /admin/stats`, `GET /admin/moderation`, `PATCH /admin/incidents/{id}/moderate`, `GET /admin/guardians`, `PATCH /admin/guardians/{id}/verify`, `GET /admin/audit-logs` | `admin` role |
| **Responder (RBAC)** | `GET /responders/queue`, `POST /responders/events/{id}/assign`, `POST /responders/events/{id}/resolve` | `responder` / `admin` |
| **WebSocket** | `WS /api/v1/ws/safety/{channel_id}` | Channel stream |
