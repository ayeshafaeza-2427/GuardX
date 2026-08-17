# 🛡️ ResQ AI — Personal Safety & Emergency Response

ResQ AI is an intelligent, multi-layered personal safety and emergency response mobile application built with Flutter, Riverpod, GoRouter, Material 3, service abstractions, and offline-first queueing architecture.

---

## 🌟 Primary Features

1. **Instant SOS Emergency Activation**: 2-second hold circular SOS button with animated pulse feedback and 3-second safety cancellation countdown.
2. **Multi-Layer Alert System**: Visual status tracking for Layer 1 (Trusted Contacts), Layer 2 (Community Guardians), and Layer 3 (Authorities / Police Dispatch).
3. **Offline-First Event Queue**: Local storage repository that queues emergency events, SMS fallback payloads, and evidence metadata when network connectivity is lost, auto-syncing when online.
4. **Emergency SMS Fallback**: Interface-driven SMS service transmitting instant emergency alerts and live GPS maps links to priority contacts.
5. **Shake & Sensor SOS Triggers**: Accelerometer-based shake gesture detection with confirmation countdown.
6. **Voice SOS Architecture**: Local phrase detection trigger ("Help", "SOS").
7. **Interactive Safety Map & Escape Guidance**: Map visualization with danger zone overlays, police stations, hospitals, safe havens, and smart route scoring ("Safest" vs "Fastest").
8. **AI Context Risk Scoring**: 0–100 safety score gauge assessing solo movement, time of day, crowd density, and danger zone proximity.
9. **Smart Safety Check-In**: Configurable destination arrival timers with automatic contact escalation upon missed check-in.
10. **Live Trip Monitoring**: Track route deviations, unexpected stops, and prolonged inactivity.
11. **Community Guardian Network**: Nearby emergency alerts feed with distance calculations and responder dispatch buttons.
12. **Evidence Vault & Incident Reports**: Automated audio recording and GPS log collection producing verifiable chronological incident reports.
13. **Discreet Stealth Mode**: Calculator-disguised UI mask with hidden emergency triggers.
14. **Low Battery Mode**: Power preservation settings optimizing background polling during low charge.

---

## 🏗️ Architecture & Project Structure

ResQ AI follows a clean, decoupled architecture:

```
lib/
├── app/                  # App config, router, Material 3 themes & design tokens
├── models/               # Strongly typed data models (User, EmergencyEvent, DangerZone, etc.)
├── services/             # Service interfaces and dual implementations (Mock vs Production)
│   ├── interfaces/       # Abstract service contracts
│   ├── mock/             # Startup-grade mock implementations (Demo Mode)
│   └── production/       # Production Firebase & Twilio placeholders
├── repositories/         # Repository pattern & offline queue persistence
├── providers/            # Riverpod state management & reactive providers
├── screens/              # 30 full-featured responsive mobile screens
├── widgets/              # Reusable custom UI components (SosButton, SafetyStatusCard, etc.)
├── utils/                # Validators, date/time formatters, constants
└── mock/                 # Realistic startup datasets
```

---

## 🚀 Getting Started & Running in Demo Mode

ResQ AI is configured out-of-the-box with **Demo Mode enabled (`AppConfig.demoMode = true`)**. You can run and explore the full mobile app without configuring external API keys.

### Prerequisites
- Flutter SDK `>=3.0.0`
- Dart SDK `>=3.0.0`

### Step 1: Install Dependencies
```bash
flutter pub get
```

### Step 2: Run Static Analysis
```bash
flutter analyze
```

### Step 3: Run Automated Tests
```bash
flutter test
```

### Step 4: Launch Application
```bash
flutter run
```

---

## 🔑 Production Setup & Environment Variables

To connect ResQ AI to production services:

1. Copy `.env.example` to `.env`.
2. Populate your production credentials:
   ```env
   DEMO_MODE=false
   GOOGLE_MAPS_API_KEY=your_google_maps_key
   FIREBASE_PROJECT_ID=your_firebase_project_id
   TWILIO_ACCOUNT_SID=your_twilio_account_sid
   TWILIO_AUTH_TOKEN=your_twilio_auth_token
   TWILIO_PHONE_NUMBER=+12345678901
   ```
3. Update `lib/app/app_config.dart` to toggle production implementations in Riverpod service providers.

---

## 📄 License
This project is built for the ResQ AI personal safety initiative.
