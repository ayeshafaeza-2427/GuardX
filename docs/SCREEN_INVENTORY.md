# GuardX — Complete Screen & Feature Inventory (Stitch Export Analysis)

> **GuardX — Intelligence that protects.** (Previously *ResQ AI*)  
> Source analyzed: `stitch_guardx_safety_ecosystem/` (Google Stitch export — 21 screens + `guardx_design_system.md`)

## 1. Repository Audit Findings

- **Stitch Export**: Present in `stitch_guardx_safety_ecosystem/stitch_guardx_safety_ecosystem/` containing 21 subdirectories, each with `code.html` and `screen.png`, plus `guardx_design_system.md`.
- **Technology in Export**: Static HTML5 with Tailwind CSS (Play CDN + custom GuardX `tailwind.config` theme tokens), inline SVGs (charts, route maps, shield logo), Google Fonts (`Plus Jakarta Sans`, `Rubik`, `Spline Sans Mono`, `Material Symbols Outlined`), and lightweight inline JS for theme toggles/interactive tabs. No external bitmap image dependencies.
- **Existing Flutter / ResQ AI Repository**: **Not found inside this workspace (`c:\Users\Admin\Downloads\stitch_guardx_safety_ecosystem`).** This workspace only contains the extracted Stitch export. No existing Dart/Flutter files, `pubspec.yaml`, or backend files were present to modify or preserve. A `mobile/` integration folder has been scaffolded with architecture notes and API contract readiness so the existing Flutter app can be copied in and connected cleanly in Phase 2/4.
- **Original Export Preservation**: The `stitch_guardx_safety_ecosystem/` directory is preserved completely untouched as the visual source of truth.

## 2. Design System Summary

| Token | Dark Mode (Primary) | Light Mode |
|---|---|---|
| Primary | `#C3F5FF` / `#00E5FF` (Electric Cyan) | `#006875` |
| Brand Depth | `#0A1128` (Midnight Navy) | `#0A1128` |
| AI / Tertiary | `#F3E8FF` / `#7C3AED` (Violet) | `#732EE4` |
| Guardian / Teal | `#14B8A6` | `#14B8A6` |
| Background / Surface | `#0D1516` | `#F3FBFC` |
| Surface Low / Lowest | `#151D1E` / `#080F11` | `#EDF5F7` / `#FFFFFF` |
| Surface Container / High | `#192122` / `#242B2D` | `#E8EFF1` / `#E2E9EB` |
| Safe / Caution / Emergency | `#059669` / `#F59E0B` / `#DC2626` | Same semantic tokens |

Typography: **Plus Jakarta Sans** (display/headlines/titles/labels), **Rubik** (body copy), **Spline Sans Mono** (coordinates, scores, timers, hashes with `tabular-nums`).

## 3. Complete 21-Screen Stitch Inventory → Next.js Route Map

| # | Stitch Folder | Original Layout | Next.js Route | Module | Key Interactive Features |
|---|---|---|---|---|---|
| 1 | `guardx_splash_onboarding` | Mobile | `/onboarding` | Core | Splash branding, language selector, 4-step carousel (Welcome, Safety Circle, AI Monitoring, Medical Card), theme toggle, Get Started/Skip/Sign In |
| 2 | `guardx_login_sign_up` | Mobile | `/auth` | Core | Tabs (Sign In, Sign Up, Verify OTP, Forgot Password), validation, biometric preview, demo sign-in |
| 3 | `guardx_mobile_safety_dashboard` | Mobile | `/dashboard` | Core | AI Safety Score card, 2-second Hold-for-SOS button + countdown cancel, Discreet/Voice/Shake SOS triggers, Evening Check-In, Mini Map, Quick Actions, Safety Circle |
| 4 | `guardx_web_safety_overview` | Desktop | `/` (and `/overview`) | Core | Personal/Responder mode switcher, AI Safety Score breakdown, Live Safety Map & Safest Route card, Smart Check-In tracker, GuardX Copilot quick prompt |
| 5 | `guardx_active_emergency_sos` | Fullscreen | `/sos` | Emergency | Active SOS banner, elapsed timer, Silent Mode toggle, Vault Audio indicator, Layer 1/2/3 live acknowledgment cards (honestly labeled Demo Simulation), Call 911, Circle Audio, Med Card, Mark Safe / Cancel False Alarm |
| 6 | `guardx_ai_risk_digital_twin` | Mobile/Web | `/intelligence` | Intelligence | AI Safety Score gauge, Explainable AI Factors with weights, Safety Digital Twin timeline slider (`Now` vs `11:30 PM` vs future windows), predictive recommendations |
| 7 | `guardx_intelligent_safety_map_routes` | Mobile/Web | `/map` | Maps | Interactive map canvas (with layer toggles: Risk Heatmap, Safe Zones, Guardians, Incidents), 3-route comparison drawer, Start Live Safe Journey |
| 8 | `guardx_journey_planner_navigation` | Desktop/Web | `/journey` | Maps | Origin/destination inputs, 5-mode route comparison (Safest, Public Transport, Balanced, Fastest, Night-Lit), live route map, deviation alert simulation, Live Monitoring toggle |
| 9 | `guardx_smart_safety_check_in` | Mobile/Web | `/check-in` | Network | Active check-in countdown, grace period escalation timeline, Confirm Safe Arrival, Extend Timer, Create Recurring Routine form |
| 10 | `guardx_safety_circle` | Mobile/Web | `/circle` | Network | Priority contacts list, Add Contact modal/form, Share Live Location consent link creator, Call/Message triggers, permissions toggles |
| 11 | `guardx_family_safety_dashboard` | Desktop/Web | `/family` | Network | Family safety group overview, member status cards (incl. Elderly Mode), Group Safety Check trigger, geofence & battery status |
| 12 | `guardx_community_guardian_hub` | Desktop/Web | `/guardians` | Network | Guardian On-Duty toggle, nearby assistance request queue, Accept & Coordinate, Report Abuse, Safe Assistance Guidelines |
| 13 | `guardx_guardx_copilot_ai` | Mobile/Web | `/copilot` | AI | Conversational interface, language switcher (EN/HI/TE/UR), quick prompts (First-aid, Earthquake drill, Test voice SOS), voice input simulation, explainability notice, conversation history |
| 14 | `guardx_community_incident_reporting` | Desktop/Web | `/incidents` | Incidents | Hazard submission form with category/severity/location, Verified Community Feed, search & filter, upvote/verify action |
| 15 | `guardx_emergency_evidence_vault` | Desktop/Web | `/evidence` | Incidents | Chronological incident timeline, encrypted attachment cards (audio/photo/GPS/hash), Share with Consent modal, Delete Record confirmation |
| 16 | `guardx_medical_profile_offline_mode` | Mobile/Web | `/medical` | Incidents | Tabbed Offline Emergency & Medical Profile, blood type/allergies/medications editor, Offline SMS SOS Simulator (clearly labeled TEST ONLY), local queue status, QR Emergency Card |
| 17 | `guardx_notifications_disaster_alerts` | Mobile/Web | `/alerts` | Incidents | Filterable alerts & notifications feed, active Disaster Alert center (Coastal Wind & Flood Advisory), preparedness checklist link, mark-read actions |
| 18 | `guardx_safety_analytics_preparedness` | Desktop/Web | `/analytics` | Management | Interactive safety score trend charts, Preparedness Checklist, First-Aid & Safety Education guides, Run Simulated SOS Drill |
| 19 | `guardx_profile_settings_privacy` | Mobile/Web | `/profile` | Core | Profile overview, SOS/Voice/Discreet/Shake triggers, Accessibility & Language settings, Theme toggle, Privacy & Consent toggles, Safety Modes (Campus/Solo/Night/Elderly), Wearable UI status, Export Encrypted Data |
| 20 | `guardx_emergency_responder_operations` | Desktop | `/responder` | Management | Role-gated Responder Dispatch Center, live Incident Queue, Acknowledge & Assign Unit, Resolve, tactical map with ETA & coordinates |
| 21 | `guardx_admin_command_center` | Desktop | `/admin` | Management | Platform KPI cards, Governance & Moderation Queue, Audit & Delivery Health metrics, AI model telemetry, filterable moderation actions |

## 4. Additional Required Features Integrated Beyond Base Stitch Screens

To satisfy every requirement in the GuardX Phase 1 specification without leaving dead controls or missing modules:
- **Safety Modes Panel** (`/modes` + integrated in `/profile`): Campus Safety, Solo Traveller, Night Travel, Elderly Safety, Wearable Companion interface.
- **Emergency QR Card** (integrated inside `/medical` as a printable/viewable QR-styled Emergency Card with consent toggle).
- **Forgot Password Flow** (dedicated tab/view inside `/auth`).
- **Shake SOS / Silent SOS / Voice SOS / Cancellation Countdown** (integrated into `/dashboard` and global Quick SOS modal with explicit simulation/demo labeling).
- **Role-Based Sidebar & Navigation Shell**: Personal / Responder / Admin workspace switcher, collapsible desktop left rail (`240px`), mobile bottom navigation bar (`Home`, `Map`, `Copilot`, `Circle`, `Profile`) + floating/accessible SOS trigger.
- **Full Light & Dark Theme Persistence** across all 21 screens.
- **Explicit Honesty & Safety Disclaimers** throughout SOS, AI Copilot, Risk Score, Offline Mode, and Responder dashboards.
