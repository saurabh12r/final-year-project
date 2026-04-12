# 🛡️ SAHAYA-NET — Women Safety SOS Application

> **Guardian** is a real-time, community-powered emergency response platform built for women's safety. When a user triggers an SOS, the system instantly identifies nearby volunteers, notifies them in batches, creates an emergency group chat, and tracks the entire lifecycle of the response — all in real time.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Key Features](#key-features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Architecture](#architecture)
- [Firestore Database Schema](#firestore-database-schema)
- [Cloud Functions](#cloud-functions)
- [Flutter App — Features & Screens](#flutter-app--features--screens)
- [Core Services](#core-services)
- [App Navigation](#app-navigation)
- [Getting Started](#getting-started)
  - [Prerequisites](#prerequisites)
  - [Firebase Setup](#firebase-setup)
  - [Backend (Cloud Functions)](#backend-cloud-functions)
  - [Flutter App](#flutter-app)
- [Environment & Configuration](#environment--configuration)
- [Security Rules](#security-rules)
- [Contributing](#contributing)
- [License](#license)

---

## Overview

**SAHAYA-NET** (code-named **Guardian**) is a full-stack emergency SOS application designed to connect people in danger with nearby volunteers in real time. The system uses a **batch-based matching strategy** (inspired by Uber's dispatching model) to minimize response time and maximize reliability.

### How It Works

1. 🚨 **User triggers SOS** — via button tap, hardware trigger, or Bluetooth device.
2. 📍 **System locates nearby users** — using geolocation + Firestore geo queries.
3. 📲 **Batch FCM notifications** — 3 nearby users notified at a time; 15–20 second timeout per batch.
4. ✅ **First ACCEPT wins** — helper is assigned, all other notifications stopped.
5. 💬 **Emergency group chat created** — 6-hour time-limited encrypted chat between sender & helper.
6. 📊 **SOS history logged** — every event recorded for accountability.

---

## Key Features

| Feature | Description |
|---|---|
| 🚨 **One-tap SOS** | Instantly broadcasts an emergency alert |
| 📍 **Real-time Location Tracking** | Continuous background GPS tracking |
| 🔔 **FCM Push Notifications** | Foreground, background & terminated state notifications |
| 👥 **Batch Volunteer Matching** | Uber-like dispatch — 3 nearest helpers notified at once |
| 💬 **Emergency Group Chat** | Temporary, time-locked 6-hour encrypted chat room |
| 📜 **Alert History** | Full SOS history for both senders and helpers |
| 🔵 **BLE Hardware Trigger** | Trigger SOS via Bluetooth Low Energy wearable device |
| 🔕 **Foreground Service** | Persistent background service on Android to prevent kill |
| 👤 **User Profile & Contacts** | Emergency contacts management |
| 🌍 **Auto Locale** | Country-code-aware phone number input |
| 🔒 **Authentication** | Phone + OTP-based Firebase Auth |

---

## Tech Stack

### 📱 Frontend — Flutter App (`/sos`)

| Technology | Package | Version |
|---|---|---|
| Framework | Flutter (Dart) | SDK `^3.9.2` |
| State Management | GetX | `^4.7.3` |
| Firebase Core | `firebase_core` | `^3.8.1` |
| Authentication | `firebase_auth` | `^5.3.4` |
| Database | `cloud_firestore` | `^5.6.12` |
| Push Notifications | `firebase_messaging` | `^15.2.10` |
| Local Notifications | `flutter_local_notifications` | `^20.1.0` |
| Geolocation | `geolocator` | `^14.0.2` |
| Permissions | `permission_handler` | `^12.0.1` |
| BLE | `flutter_reactive_ble` | `^5.4.1` |
| Foreground Service | `flutter_foreground_task` | `^9.2.1` |
| Fonts | `google_fonts` | `^8.0.2` |
| URL Launcher | `url_launcher` | `^6.3.1` |
| Shared Preferences | `shared_preferences` | `^2.5.3` |
| Device Info | `device_info_plus` | `^11.2.0` |
| SVG Support | `flutter_svg` | `^2.2.4` |
| Country Codes | `country_code_picker` | `^3.4.1` |

### ☁️ Backend — Cloud Functions (`/functions`)

| Technology | Package | Version |
|---|---|---|
| Runtime | Node.js | `20` |
| Language | TypeScript | `^5.7.3` |
| Firebase Admin | `firebase-admin` | `^13.6.0` |
| Cloud Functions | `firebase-functions` | `^7.0.0` |
| Geo Queries | `geofire-common` | `^6.0.0` |
| Linting | ESLint + TypeScript ESLint | `^9.39.2` |

---

## Project Structure

```
ss/                                     # Monorepo root
├── sos/                                # Flutter application
│   ├── lib/
│   │   ├── main.dart                   # App entry point (GuardianApp)
│   │   ├── firebase_options.dart       # Firebase platform config
│   │   ├── bindings/
│   │   │   └── initial_binding.dart    # GetX dependency injection
│   │   ├── routes/
│   │   │   ├── app_routes.dart         # Named route constants
│   │   │   └── app_pages.dart          # Route-to-page mappings
│   │   ├── core/
│   │   │   ├── services/               # Background & utility services
│   │   │   │   ├── app_state_service.dart
│   │   │   │   ├── auth_uid_cache.dart
│   │   │   │   ├── ble_connection_service.dart
│   │   │   │   ├── direct_chat_service.dart
│   │   │   │   ├── fcm_service.dart
│   │   │   │   ├── fcm_token_service.dart
│   │   │   │   ├── location_service.dart
│   │   │   │   ├── safety_foreground_service.dart
│   │   │   │   ├── sos_action_handler.dart
│   │   │   │   ├── sos_alert_check.dart
│   │   │   │   ├── sos_chat_service.dart
│   │   │   │   ├── sos_hardware_trigger.dart
│   │   │   │   ├── sos_incoming_watcher.dart
│   │   │   │   ├── sos_local_notifications.dart
│   │   │   │   └── sos_service.dart
│   │   │   ├── theme/                  # App theme tokens & dark theme
│   │   │   ├── ble/                    # BLE scanning & pairing logic
│   │   │   └── widgets/                # Shared/reusable widgets
│   │   └── features/
│   │       ├── auth/                   # Login, OTP, Sign-up screens
│   │       ├── dashboard/              # Home screen & SOS trigger
│   │       ├── sos/
│   │       │   ├── sender/             # SOS sender flow (panic mode)
│   │       │   ├── incoming/           # Incoming SOS alert handling
│   │       │   └── helper/             # Helper response flow
│   │       ├── alerts/                 # SOS history & alert details
│   │       ├── chat/                   # Emergency & direct chat rooms
│   │       ├── profile/                # User profile & edit screen
│   │       └── settings/               # App settings & preferences
│   ├── android/                        # Android platform files
│   ├── ios/                            # iOS platform files
│   ├── firestore.rules                 # Firestore security rules
│   ├── firebase.json                   # Firebase project config
│   ├── pubspec.yaml                    # Flutter dependencies
│   └── pubspec.lock
│
└── functions/                          # Firebase Cloud Functions (TypeScript)
    ├── src/
    │   ├── index.ts                    # Function exports entry point
    │   ├── triggers/                   # Firestore event triggers
    │   │   ├── onSOSCreated.ts         # Fired when new SOS is created
    │   │   ├── onSOSResponse.ts        # Handles ACCEPT / DECLINE / TIMEOUT
    │   │   ├── onSOSStatusChanged.ts   # SOS lifecycle state changes
    │   │   ├── onGroupCreated.ts       # Initializes emergency chat group
    │   │   └── onGroupMessageCreated.ts# Chat message events & push notify
    │   ├── scheduled/                  # Cron-triggered functions
    │   │   ├── checkSOSExpiry.ts       # Moves expired SOS batches forward
    │   │   ├── lockGroupChat.ts        # Locks expired group chats
    │   │   └── cleanupHistory.ts       # Cleans up old notification logs
    │   ├── tasks/                      # Task queue handlers
    │   ├── scripts/                    # Utility / migration scripts
    │   └── utils/                      # Shared helper utilities
    ├── package.json
    ├── tsconfig.json
    └── firebase.json
```

---

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                     FLUTTER APP (Android/iOS)            │
│                                                          │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌────────┐  │
│  │  Auth    │  │Dashboard │  │  Chat    │  │Alerts  │  │
│  │(Phone+  │  │(SOS Btn) │  │(Group & │  │(History│  │
│  │  OTP)   │  │          │  │ Direct) │  │& Detail│  │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └───┬────┘  │
│       │              │              │             │       │
│  ┌────▼──────────────▼──────────────▼─────────────▼────┐ │
│  │           GetX State Management + Services           │ │
│  │  LocationService │ FCMService │ SosService │ BLE     │ │
│  └────────────────────────┬─────────────────────────────┘ │
└───────────────────────────│─────────────────────────────┘
                            │ Read / Write
              ┌─────────────▼──────────────┐
              │   FIREBASE FIRESTORE DB    │
              │  (Real-time sync, Geo)     │
              └──────────┬─────────────────┘
                         │ Triggers
              ┌──────────▼──────────────────┐
              │  FIREBASE CLOUD FUNCTIONS   │
              │  onSOSCreated               │
              │  onSOSResponse              │
              │  handleBatchTimeout (cron)  │
              │  onGroupCreated             │
              │  lockGroupChat (cron)       │
              └──────────┬──────────────────┘
                         │ Push
              ┌──────────▼──────────────────┐
              │  FIREBASE CLOUD MESSAGING  │
              │  (FCM — Batch Notifications)│
              └─────────────────────────────┘
```

---

## Firestore Database Schema

### Collections

| Collection | Description |
|---|---|
| `users` | User profiles, location, FCM token, availability |
| `sos_requests` | Active SOS events with candidate queue & status |
| `sos_responses` | Individual helper responses (ACCEPT/DECLINE/TIMEOUT) |
| `sos_groups` | Emergency chat groups linking sender & helper |
| `chats` | Both SOS chat rooms and direct 1:1 chats |
| `chats/{id}/messages` | Individual chat messages |
| `sos_history` | Permanent audit log of all completed SOS events |
| `notification_logs` | FCM delivery tracking per SOS |

### `users/{userId}`
```json
{
  "name": "Saurabh",
  "phone": "+91XXXXXXXXXX",
  "email": "user@email.com",
  "fcmToken": "...",
  "isAvailable": true,
  "activeSOSId": null,
  "location": {
    "lat": 18.5204,
    "lng": 73.8567,
    "geoPoint": "GeoPoint",
    "updatedAt": "Timestamp"
  },
  "emergencyContacts": [],
  "createdAt": "Timestamp"
}
```

### `sos_requests/{sosId}`
```json
{
  "senderId": "user_1",
  "status": "SEARCHING | ACTIVE | FAILED | COMPLETED",
  "lat": 18.5204,
  "lng": 73.8567,
  "candidateQueue": [],
  "currentBatchIndex": 0,
  "batchSize": 3,
  "primaryHelperId": null,
  "createdAt": "Timestamp",
  "resolvedAt": null
}
```

### `sos_groups/{groupId}`
```json
{
  "sosId": "sos_123",
  "senderId": "user_1",
  "helperId": "user_5",
  "members": ["user_1", "user_5"],
  "chatEnabled": true,
  "createdAt": "Timestamp",
  "expiresAt": "Timestamp (+6 hrs)",
  "lockedAt": null
}
```

---

## Cloud Functions

### Firestore Triggers

| Function | Trigger | Description |
|---|---|---|
| `onSOSCreated` | `sos_requests/{sosId}` (onCreate) | Fetches nearby users, builds candidate queue, sends first batch of FCM notifications |
| `onSOSResponse` | `sos_responses/{responseId}` (onCreate) | Handles ACCEPT (creates group, stops notifications) or DECLINE/TIMEOUT (advances batch) |
| `onSOSStatusChanged` | `sos_requests/{sosId}` (onUpdate) | Handles overall SOS lifecycle transitions |
| `onGroupCreated` | `sos_groups/{groupId}` (onCreate) | Sets chat expiry time (createdAt + 6 hours) |
| `onGroupMessageCreated` | `sos_groups/{groupId}/messages` (onCreate) | Sends real-time chat push notifications |

### Scheduled Functions (Cron)

| Function | Schedule | Description |
|---|---|---|
| `checkSOSExpiry` | Every 1 min | Detects batch timeouts — advances to next batch or marks SOS as `FAILED` |
| `lockGroupChat` | Periodic | Finds expired groups and sets `chatEnabled = false` |
| `cleanupHistory` | Periodic | Purges stale notification logs |

### Batch Matching Logic

```
SOS Created
    └── Fetch top 10 nearest available users
            └── Send FCM to Batch 1 (users 0-2)
                    ├── ACCEPT → Create group, lock SOS as ACTIVE, stop all FCM
                    ├── DECLINE / TIMEOUT (all 3)
                    │       └── Send FCM to Batch 2 (users 3-5)
                    │               └── ...repeat...
                    └── No users left → SOS status = FAILED
```

**Timeout Rules:**
- Batch response window: **15–20 seconds**
- Group chat active duration: **6 hours**
- Late responses after ACCEPT are silently ignored

---

## Flutter App — Features & Screens

### 🔐 Auth (`/auth`)
- **Login** — Phone number entry with country code picker
- **OTP Verification** — Firebase phone auth OTP screen
- **Sign Up** — New user registration with name, email, phone

### 🏠 Dashboard (`/dashboard`)
- Central home screen with large SOS trigger button
- Shows current user availability status
- Navigation to all sections of the app

### 🚨 SOS Flows (`/sos`)
- **Sender** — Panic mode UI shown while system searches for helpers; allows cancel
- **Incoming** — Full-screen incoming SOS alert with ACCEPT / DECLINE action
- **Helper** — Active assistance screen with navigator link to sender's location

### 📜 Alerts (`/alerts`, `/alert_detail`)
- Complete history of sent and received SOS events
- Detailed view with timestamps, locations, and resolution status

### 💬 Chat (`/chat`)
- **SOS group chat** — Time-locked emergency chat with helper
- **Direct 1:1 chat** — Persistent chat between users
- Real-time message sync via Firestore listeners

### 👤 Profile (`/profile`, `/edit_profile`)
- User info display and edit capability
- Emergency contacts management

### ⚙️ Settings (`/settings`)
- App preferences
- Notification settings
- BLE device pairing
- Logout

---

## Core Services

| Service | File | Description |
|---|---|---|
| `AppStateService` | `app_state_service.dart` | Global reactive login state |
| `AuthUidCache` | `auth_uid_cache.dart` | Persists UID to SharedPreferences for offline access |
| `LocationService` | `location_service.dart` | Continuous GPS tracking + Firestore geo updates |
| `FcmService` | `fcm_service.dart` | FCM token refresh, notification routing, background handler |
| `FcmTokenService` | `fcm_token_service.dart` | Writes FCM token to Firestore on auth |
| `SosService` | `sos_service.dart` | Creates and manages SOS request documents |
| `SosIncomingWatcher` | `sos_incoming_watcher.dart` | Real-time listener for incoming SOS alerts |
| `SosAlertCheck` | `sos_alert_check.dart` | Checks for missed SOS on app resume |
| `SosActionHandler` | `sos_action_handler.dart` | Processes ACCEPT / DECLINE actions |
| `SosChatService` | `sos_chat_service.dart` | Manages SOS emergency chat room |
| `DirectChatService` | `direct_chat_service.dart` | Manages 1:1 direct chat rooms |
| `SosLocalNotifications` | `sos_local_notifications.dart` | Android/iOS local notification display |
| `SafetyForegroundService` | `safety_foreground_service.dart` | Android foreground service keeps app alive |
| `SosHardwareTrigger` | `sos_hardware_trigger.dart` | Physical button / BLE hardware SOS trigger |
| `BleConnectionService` | `ble_connection_service.dart` | BLE device scanning, pairing, and command relay |

---

## App Navigation

```
/login
  └── /otp
        └── /signup (new users)
              └── /dashboard ◄──────────────────────────────────┐
                    ├── /sos_sender (SOS triggered by user)      │
                    ├── /alert_incoming (SOS received)           │
                    ├── /alerts                                  │
                    │     └── /alert_detail                      │
                    ├── /chat (group or direct)                  │
                    ├── /profile                                 │
                    │     └── /edit_profile                      │
                    └── /settings ───────────────────────────────┘
```

---

## Getting Started

### Prerequisites

- **Flutter SDK** ≥ 3.9.2
- **Dart SDK** ≥ 3.x
- **Node.js** 20.x
- **Firebase CLI** (`npm install -g firebase-tools`)
- A Firebase project with the following services enabled:
  - Authentication (Phone provider)
  - Firestore Database
  - Cloud Functions
  - Cloud Messaging (FCM)

---

### Firebase Setup

1. Go to [Firebase Console](https://console.firebase.google.com/) and create a project.
2. Enable **Phone Authentication** under Authentication → Sign-in method.
3. Create a **Firestore Database** in production mode.
4. Enable **Cloud Functions** (Blaze plan required).
5. Download `google-services.json` for Android and place it at:
   ```
   sos/android/app/google-services.json
   ```
6. Download `GoogleService-Info.plist` for iOS and place it at:
   ```
   sos/ios/Runner/GoogleService-Info.plist
   ```
7. Run the FlutterFire CLI to regenerate `firebase_options.dart`:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

---

### Backend (Cloud Functions)

```bash
# Navigate to the functions directory
cd functions

# Install dependencies
npm install

# Login to Firebase
firebase login

# Select your Firebase project
firebase use --add

# Build TypeScript
npm run build

# Deploy functions to Firebase
npm run deploy

# Or emulate locally
npm run serve
```

---

### Flutter App

```bash
# Navigate to the Flutter project
cd sos

# Get all Flutter dependencies
flutter pub get

# Run on a connected device
flutter run

# Build for Android release
flutter build apk --release

# Build for iOS release
flutter build ios --release
```

---

## Environment & Configuration

### `sos/firebase_options.dart`
Auto-generated by FlutterFire CLI. Contains API keys and project identifiers for each platform (Android, iOS, Web, macOS). **Do not commit raw secret keys.**

### `sos/firebase.json`
Firebase project hosting, Firestore, and function configuration.

### `functions/.firebaserc`
Links the local project to the Firebase project ID.

### `functions/tsconfig.json`
TypeScript compiler config for Cloud Functions.

---

## Security Rules

Firestore security rules are located at `sos/firestore.rules`.

**Current rules cover:**
- `chats/{chatId}` — read/write restricted to participants only
- SOS chat creation requires the user to be the SOS sender
- New messages blocked in resolved/locked chats (`status != active`)
- Delete operations on messages are permanently disabled

> ⚠️ **Important:** Extend the rules to cover `users`, `sos_requests`, `sos_responses`, and other collections before going to production.

---

## Contributing

1. Fork this repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m 'Add your feature'`
4. Push to the branch: `git push origin feature/your-feature`
5. Open a Pull Request

### Code Style
- Flutter: Follow the [Dart style guide](https://dart.dev/guides/language/effective-dart/style). Run `flutter analyze` before committing.
- Functions: Run `npm run lint` before deploying.

---

## License

This project is private and not licensed for public distribution.

---

<div align="center">
  <strong>Built with ❤️ for women's safety</strong><br/>
  <em>SAHAYA-NET — Guardian SOS Platform</em>
</div>
