# 🛡️ GuardianGrid AI

### AI-Powered Personal Safety & Emergency Response Platform

**GuardianGrid AI** is a multi-layered personal safety and emergency response application built with **Flutter, Dart, Riverpod, GoRouter, Material 3, and an offline-first architecture**.

The application is designed to provide rapid emergency activation, trusted-contact escalation, community assistance, location-aware safety guidance, check-ins, trip monitoring, and evidence management — even when network connectivity is unreliable.

> ⚠️ **Important:** GuardianGrid AI is a safety-assistance prototype and should not be considered a replacement for official emergency services, law enforcement, medical services, or other professional emergency-response systems.

---

## 🚨 Why GuardianGrid AI?

During an emergency, users may have only a few seconds to react.

Traditional safety applications can depend heavily on:

* Stable internet connectivity
* Manually opening an application
* Multiple confirmation screens
* A single emergency contact
* External services being available

**GuardianGrid AI takes a layered approach.**

When an emergency is triggered, the system can progress through multiple response layers:

```text
                    🚨 EMERGENCY DETECTED
                             │
                             ▼
                    ┌─────────────────┐
                    │   SOS Trigger   │
                    └────────┬────────┘
                             │
                             ▼
                    ┌─────────────────┐
                    │ Trusted Contacts│
                    │    Layer 1      │
                    └────────┬────────┘
                             │
                             ▼
                    ┌─────────────────┐
                    │    Community    │
                    │ Guardians Layer 2│
                    └────────┬────────┘
                             │
                             ▼
                    ┌─────────────────┐
                    │ Authorities /   │
                    │ Dispatch Layer 3│
                    └─────────────────┘
```

The architecture also supports **offline event queuing**, allowing emergency events to be persisted locally and synchronized when connectivity becomes available.

---

# ✨ Core Features

| Feature                 | Description                                                  |
| ----------------------- | ------------------------------------------------------------ |
| 🚨 Instant SOS          | Press-and-hold emergency activation with safety cancellation |
| 📳 Shake SOS            | Accelerometer-based emergency trigger                        |
| 🎙️ Voice SOS           | Architecture for local emergency phrase detection            |
| 👥 Trusted Contacts     | Multi-contact emergency notification                         |
| 🛡️ Community Guardians | Nearby users can potentially respond to emergency events     |
| 📡 Offline Queue        | Stores emergency events when connectivity is unavailable     |
| 📱 SMS Fallback         | Emergency payload fallback through SMS service abstraction   |
| 🗺️ Safety Map          | Displays safety-related locations and danger zones           |
| 🧠 AI Risk Score        | Generates a contextual 0–100 safety score                    |
| 🕐 Safety Check-In      | Automatically escalates missed arrival check-ins             |
| 🚶 Trip Monitoring      | Detects unexpected route changes and prolonged inactivity    |
| 🎙️ Evidence Vault      | Stores incident-related evidence metadata                    |
| 📍 GPS Logging          | Maintains chronological location information                 |
| 🥷 Stealth Mode         | Discreet interface designed for emergency access             |
| 🔋 Low Battery Mode     | Reduces background operations when battery is low            |
| 📊 Layer Tracking       | Shows emergency escalation status in real time               |

---

# 🧠 AI Context Risk Scoring

GuardianGrid AI can calculate a contextual safety score between **0 and 100**.

Example factors include:

```text
              ┌─────────────────────┐
              │   Context Engine    │
              └──────────┬──────────┘
                         │
       ┌─────────────────┼─────────────────┐
       ▼                 ▼                 ▼
  Time of Day       Crowd Density      Danger Zones
       │                 │                 │
       └─────────────────┼─────────────────┘
                         ▼
                 ┌───────────────┐
                 │ Risk Scoring  │
                 │    Engine     │
                 └───────┬───────┘
                         ▼
                  Safety Score
                     0 ─ 100
```

The score is intended as a **decision-support indicator**, not a guarantee that a location or journey is safe.

---

# 🏗️ Architecture

GuardianGrid AI follows a layered architecture designed to keep UI, business logic, services, and persistence loosely coupled.

```text
┌─────────────────────────────────────────────┐
│                 Presentation                │
│       Screens • Widgets • GoRouter          │
└──────────────────────┬──────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────┐
│               State Management              │
│                  Riverpod                   │
└──────────────────────┬──────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────┐
│                Repositories                 │
│       Offline Queue • Persistence           │
└──────────────────────┬──────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────┐
│                  Services                   │
│ Maps • Location • SMS • Firebase • Sensors  │
└──────────────────────┬──────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────┐
│              External Systems               │
│ Firebase • Maps • SMS • GPS • Sensors       │
└─────────────────────────────────────────────┘
```

### Design Principles

* Dependency inversion
* Service abstraction
* Repository pattern
* Offline-first persistence
* Reactive state management
* Testable business logic
* Mock/production implementations
* Separation of UI and domain logic
* Fail-safe emergency event handling

---

# 📁 Project Structure

```text
lib/
├── app/
│   ├── app.dart
│   ├── app_config.dart
│   ├── router.dart
│   └── theme/
│       ├── app_theme.dart
│       └── design_tokens.dart
│
├── models/
│   ├── user.dart
│   ├── emergency_event.dart
│   ├── danger_zone.dart
│   ├── safety_score.dart
│   ├── trip.dart
│   └── check_in.dart
│
├── services/
│   ├── interfaces/
│   │   ├── location_service.dart
│   │   ├── sms_service.dart
│   │   ├── emergency_service.dart
│   │   └── sensor_service.dart
│   │
│   ├── mock/
│   │   ├── mock_location_service.dart
│   │   ├── mock_sms_service.dart
│   │   └── mock_emergency_service.dart
│   │
│   └── production/
│       ├── firebase_service.dart
│       ├── twilio_sms_service.dart
│       └── gps_location_service.dart
│
├── repositories/
│   ├── emergency_repository.dart
│   ├── offline_queue_repository.dart
│   └── evidence_repository.dart
│
├── providers/
│   ├── emergency_provider.dart
│   ├── location_provider.dart
│   ├── safety_provider.dart
│   └── trip_provider.dart
│
├── screens/
│   ├── home/
│   ├── emergency/
│   ├── map/
│   ├── contacts/
│   ├── check_in/
│   ├── trip/
│   ├── evidence/
│   └── settings/
│
├── widgets/
│   ├── sos_button.dart
│   ├── safety_status_card.dart
│   ├── risk_score_gauge.dart
│   ├── emergency_layer_card.dart
│   └── safety_map.dart
│
├── utils/
│   ├── validators.dart
│   ├── formatters.dart
│   └── constants.dart
│
└── mock/
    ├── mock_users.dart
    ├── mock_contacts.dart
    └── mock_emergencies.dart
```

---

# 🚀 Getting Started

## Prerequisites

Install:

* Flutter SDK `>=3.0.0`
* Dart SDK `>=3.0.0`
* Android Studio or VS Code
* Android emulator/device or iOS simulator/device

Verify your Flutter installation:

```bash
flutter doctor
```

---

## 1. Clone the Repository

```bash
git clone <YOUR_REPOSITORY_URL>
cd GuardianGrid-AI
```

---

## 2. Install Dependencies

```bash
flutter pub get
```

---

## 3. Run Static Analysis

```bash
flutter analyze
```

The project should complete analysis without errors before submitting changes.

---

## 4. Run Tests

```bash
flutter test
```

For additional coverage:

```bash
flutter test --coverage
```

---

## 5. Run the Application

```bash
flutter run
```

The application starts in **Demo Mode** by default.

---

# 🎮 Demo Mode

GuardianGrid AI uses dependency injection to allow the application to run without external production services.

```dart
class AppConfig {
  static const bool demoMode = true;
}
```

When Demo Mode is enabled:

```text
UI
 │
 ▼
Riverpod
 │
 ▼
Service Interface
 │
 ├── Demo Mode ──────► Mock Service
 │
 └── Production ────► Real Service
```

This makes the application easier to:

* Demonstrate
* Test
* Develop offline
* Run without API credentials
* Develop UI independently from backend services

---

# 🔌 Service Abstraction

Services should depend on interfaces rather than concrete implementations.

Example:

```dart
abstract interface class SmsService {
  Future<bool> sendEmergencyMessage({
    required String phoneNumber,
    required String message,
  });
}
```

Demo implementation:

```dart
class MockSmsService implements SmsService {
  @override
  Future<bool> sendEmergencyMessage({
    required String phoneNumber,
    required String message,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    return true;
  }
}
```

Production implementation can then be added without changing the UI layer.

---

# 📦 Offline-First Emergency Queue

Emergency events should not depend entirely on network availability.

```text
Emergency Trigger
       │
       ▼
Create Event
       │
       ▼
Persist Locally
       │
       ├──────── Online ───────► Sync Immediately
       │
       └──────── Offline ───────► Queue Event
                                      │
                                      ▼
                              Connectivity Restored
                                      │
                                      ▼
                                  Sync Queue
```

Example repository contract:

```dart
abstract interface class EmergencyRepository {
  Future<void> saveEvent(EmergencyEvent event);

  Future<List<EmergencyEvent>> getPendingEvents();

  Future<void> markAsSynced(String eventId);
}
```

This prevents an emergency event from simply disappearing because a network request failed.

---

# 📍 Emergency Event Model

Emergency events should have explicit lifecycle states.

```dart
enum EmergencyStatus {
  created,
  pending,
  notifying,
  acknowledged,
  resolved,
  failed,
}
```

Example model:

```dart
class EmergencyEvent {
  final String id;
  final DateTime createdAt;
  final double latitude;
  final double longitude;
  final EmergencyStatus status;

  const EmergencyEvent({
    required this.id,
    required this.createdAt,
    required this.latitude,
    required this.longitude,
    required this.status,
  });
}
```

---

# 🧩 Riverpod Dependency Injection

A clean provider setup keeps the application testable.

```dart
final smsServiceProvider = Provider<SmsService>((ref) {
  if (AppConfig.demoMode) {
    return MockSmsService();
  }

  return ProductionSmsService();
});
```

The UI doesn't need to know whether it is using a mock or production implementation.

---

# 🚨 SOS Interaction

The SOS interaction is intentionally designed to reduce accidental activation.

```text
Press
  │
  ▼
Hold for 2 seconds
  │
  ▼
Confirmation countdown
  │
  ├── Cancel ──► Abort
  │
  └── Confirm ─► Emergency Event
                       │
                       ▼
                 Layer 1 Alert
                       │
                       ▼
                 Layer 2 Alert
                       │
                       ▼
                 Layer 3 Alert
```

---

# 🗺️ Safety Map

The safety map architecture can support:

* Danger zones
* Police stations
* Hospitals
* Safe locations
* User location
* Route visualization
* Route risk scoring

Routes can be evaluated using separate criteria:

```text
Fastest Route
     │
     ▼
Travel Time

Safest Route
     │
     ├── Danger Zone Exposure
     ├── Crowd Density
     ├── Distance to Safe Locations
     └── Route Characteristics
```

The UI can then allow users to compare **Fastest** and **Safest** routes.

---

# 🕐 Smart Safety Check-In

Users can configure:

```text
Destination
     +
Expected Arrival Time
     +
Trusted Contacts
     │
     ▼
Check-In Timer
     │
     ├── Arrived ──► Complete
     │
     └── Missed ──► Escalation Flow
```

The escalation policy should be configurable rather than hard-coded.

---

# 🛡️ Security & Privacy

Because GuardianGrid AI handles potentially sensitive safety information, production implementations should follow strict security practices.

### Recommended principles

* Never hard-code API keys
* Never commit `.env` files
* Encrypt sensitive local data
* Minimize stored location history
* Request permissions only when required
* Clearly explain why permissions are needed
* Use secure authentication
* Apply least-privilege access rules
* Protect emergency-contact information
* Avoid storing unnecessary personal data
* Provide users with data deletion controls

### Never commit secrets

```gitignore
.env
.env.*
*.keystore
*.jks
google-services.json
GoogleService-Info.plist
```

Use environment-specific configuration for production deployments.

---

# ⚙️ Production Configuration

Create:

```text
.env
```

from:

```text
.env.example
```

Example:

```env
DEMO_MODE=false

GOOGLE_MAPS_API_KEY=your_key_here

FIREBASE_PROJECT_ID=your_project_id

TWILIO_ACCOUNT_SID=your_account_sid
TWILIO_AUTH_TOKEN=your_auth_token
TWILIO_PHONE_NUMBER=your_phone_number
```

> Never commit real credentials to GitHub.

---

# 🧪 Testing Strategy

GuardianGrid AI should use multiple testing layers.

### Unit Tests

Test:

* Risk scoring
* Validators
* Emergency state transitions
* Route scoring
* Queue operations
* Date/time logic

### Widget Tests

Test:

* SOS button
* Countdown
* Safety cards
* Risk gauge
* Emergency status UI

### Integration Tests

Test:

```text
SOS
 ↓
Create Event
 ↓
Persist Event
 ↓
Notify Contacts
 ↓
Update Status
```

Run all tests with:

```bash
flutter test
```

---

# 📊 Recommended Quality Checks

Before creating a pull request:

```bash
flutter pub get
flutter analyze
flutter test
dart format .
```

You can also verify formatting with:

```bash
dart format --output=none --set-exit-if-changed .
```

---

# 🗺️ Roadmap

### Phase 1 — Prototype

* [x] Flutter application
* [x] Material 3 UI
* [x] Riverpod architecture
* [x] Demo mode
* [x] Mock services
* [x] SOS workflow
* [x] Offline queue architecture

### Phase 2 — Smart Safety

* [ ] Production GPS integration
* [ ] Real-time map services
* [ ] Contextual risk engine
* [ ] Trip monitoring
* [ ] Smart check-ins
* [ ] Sensor-based triggers

### Phase 3 — Emergency Network

* [ ] Trusted contact notifications
* [ ] Community guardian network
* [ ] Emergency response dashboard
* [ ] Real-time event updates

### Phase 4 — Production

* [ ] Firebase backend
* [ ] Secure authentication
* [ ] Production notification infrastructure
* [ ] Security audit
* [ ] Performance optimization
* [ ] Accessibility audit
* [ ] Automated CI/CD

---

# 🌟 What Makes GuardianGrid AI Different?

GuardianGrid AI is not designed around a single SOS button.

It combines:

```text
       ┌──────────────────────────┐
       │      Emergency SOS       │
       └────────────┬─────────────┘
                    │
      ┌─────────────┼─────────────┐
      ▼             ▼             ▼
   Sensors        Voice         Manual
      │             │             │
      └─────────────┼─────────────┘
                    ▼
             Context Engine
                    │
                    ▼
             Risk Assessment
                    │
                    ▼
          Multi-Layer Response
                    │
       ┌────────────┼────────────┐
       ▼            ▼            ▼
   Contacts     Guardians    Authorities
                    │
                    ▼
             Evidence + Logs
```

The goal is to create a **resilient, modular, and extensible safety platform** rather than a single-purpose emergency button.

---

# 🤝 Contributing

Contributions are welcome.

### Development workflow

```bash
git checkout -b feature/your-feature
```

Make your changes, then run:

```bash
dart format .
flutter analyze
flutter test
```

Commit:

```bash
git add .
git commit -m "feat: add your feature"
```

Push:

```bash
git push origin feature/your-feature
```

Then open a Pull Request.

---

# 📜 License

This project is developed as part of the **GuardianGrid AI personal safety initiative**.

See the repository license for applicable usage and distribution terms.

---

# 👩‍💻 Built With

* **Flutter**
* **Dart**
* **Riverpod**
* **GoRouter**
* **Material 3**
* **Firebase** — planned production backend
* **Google Maps** — planned mapping integration
* **Twilio** — planned SMS infrastructure

---

## ⭐ Support the Project

If you find GuardianGrid AI interesting:

⭐ Star the repository
🍴 Fork the project
🐛 Report issues
💡 Suggest improvements
🤝 Contribute

**Building safer technology, one layer at a time. 🛡️**
