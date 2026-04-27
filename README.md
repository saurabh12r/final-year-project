<div align="center">

<h1>🛡️ Sahaya-Net</h1>
<p><strong>A real-time women safety SOS platform — Flutter · Firebase · ESP32 BLE wearable</strong></p>

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Firestore%20%7C%20FCM%20%7C%20Auth-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![TypeScript](https://img.shields.io/badge/Cloud%20Functions-TypeScript-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org)
[![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)](https://www.android.com)
[![Arduino](https://img.shields.io/badge/Hardware-ESP32--C3-00979D?logo=arduino&logoColor=white)](https://www.arduino.cc)
[![License](https://img.shields.io/badge/License-Private-red)](#)

</div>

---

## 🚀 Highlights

- ⚡ Real-time SOS dispatch with **< 5 s response latency**
- 🎯 Sequential nearest-helper matching with automatic 60-second timeout fallback
- 📡 BLE wearable button — trigger SOS even when the phone is pocketed
- 🔒 Race-condition-safe Firestore transactions prevent double-acceptance
- 🔋 Background-safe foreground service keeps BLE + GPS alive on Android

---

## 📖 Description

**Sahaya-Net** is a full-stack women safety application that lets a person in distress send a real-time SOS alert automatically routed to the nearest available community member.

The system uses **geospatial querying (Haversine), FCM push notifications, and a sequential helper-matching engine** to connect the sender with a live helper within seconds. A custom **XIAO ESP32-C3 BLE wearable** (embedded inside a wristwatch casing) lets the user silently trigger an SOS without even taking out their phone.

---

## ✨ Features

| # | Feature | Detail |
|---|---|---|
| 1 | 🚨 **One-tap SOS** | Sends live GPS co-ordinates to Firestore instantly |
| 2 | 🔍 **Sequential Matching** | Ranks up to 10 nearest helpers (50 km radius), notifies one-by-one |
| 3 | ⏱️ **60-s Timeout Queue** | Cloud Task auto-advances to next helper on no response |
| 4 | 📲 **FCM Push Alerts** | Actionable ACCEPT / DECLINE notifications in all app states |
| 5 | 💬 **Emergency Group Chat** | Auto-created 6-hour time-limited chat between sender & helper |
| 6 | 📍 **Continuous Location Sync** | Background GPS throttled to ≥ 30 s or ≥ 15 m movement |
| 7 | 🔵 **BLE Wearable Trigger** | XIAO ESP32-C3 watch sends `"1"` over GATT → silent SOS |
| 8 | 🔔 **Local Notifications** | Rich actionable alerts even when app is terminated |
| 9 | 🔐 **Phone OTP Auth** | Firebase Auth with country-code picker |
| 10 | 📜 **Alert History** | Full log of past sent and received SOS events |
| 11 | 🕐 **Auto-Expiry & Cleanup** | Scheduled functions expire stale requests, lock chats, purge old history |

---

## 🛠️ Tech Stack

### 📱 Mobile — Flutter (Android)

| Package | Purpose |
|---|---|
| `flutter` + `get` | UI framework + reactive state, DI, routing |
| `firebase_auth` | Phone OTP authentication |
| `cloud_firestore` | Real-time database & transactions |
| `firebase_messaging` | FCM push delivery |
| `flutter_reactive_ble` | BLE scan, connect, GATT characteristic notify |
| `flutter_foreground_task` | Android foreground service (BLE + GPS persistence) |
| `flutter_local_notifications` | Actionable local notifications |
| `geolocator` | High-accuracy GPS streaming |
| `google_fonts` | Custom typography |

### ☁️ Backend — Firebase Cloud Functions (TypeScript)

| Function | Trigger | Purpose |
|---|---|---|
| `onSOSCreated` | Firestore write | Find helpers, build queue, notify first candidate |
| `onSOSResponse` | Firestore write | Handle ACCEPT (transaction) / DECLINE (advance queue) |
| `onSOSStatusChanged` | Firestore update | Archive to history, reset user availability |
| `advanceToNext` | Cloud Task (60 s) | Auto-timeout if helper doesn't respond |
| `onGroupCreated` | Firestore write | Send chat-ready FCM to both members |
| `onGroupMessageCreated` | Firestore write | Notify group members of new messages |
| `checkSOSExpiry` | Cron (scheduled) | Mark stale SEARCHING/ACTIVE requests as FAILED |
| `lockGroupChat` | Cron (scheduled) | Lock expired group chats after 6 hours |
| `cleanupHistory` | Cron (scheduled) | Delete `sos_history` entries older than 90 days |

### ⚙️ Hardware — XIAO ESP32-C3 BLE Wearable

- **Microcontroller:** Seeed Studio XIAO ESP32-C3
- **Power:** 3.3 V LiPo battery
- **Trigger:** Tactile push button on GPIO 19 (internal pull-up)
- **Communication:** BLE GATT Server — notifies characteristic `"1"` on press
- **Form factor:** Embedded inside a sport-watch casing

---

## 🏗️ Architecture Overview

```
┌────────────────────────────────────────────────────────┐
│               Flutter App (Android)                    │
│                                                        │
│  Dashboard · SOS Sender · SOS Helper · Chat · Alerts  │
│                                                        │
│  ── Core Services (GetX Singletons) ──────────────────│
│  LocationService  FcmService  BleConnectionService     │
│  SosIncomingWatcher  SafetyForegroundService           │
│  SosActionHandler    SosAlertCheck                     │
└───────────────────────┬────────────────────────────────┘
                        │  Firestore SDK / FCM
┌───────────────────────▼────────────────────────────────┐
│                Firebase Platform                       │
│                                                        │
│  sos_requests/{sosId} ──► onSOSCreated                 │
│       │                      │                         │
│       │               findNearbyHelpers                │
│       │             (Haversine, ≤ 50 km)               │
│       │                      │                         │
│       │            notify candidateQueue[0]            │
│       │            + Cloud Task (60 s timeout)         │
│       │                      │                         │
│  sos_responses/ ──► onSOSResponse                      │
│       │            ACCEPT → ACTIVE + group + FCM       │
│       │            DECLINE → advanceToNext             │
│       │                                                │
│  onSOSStatusChanged → write history · reset users      │
└────────────────────────────────────────────────────────┘
                        ▲
         XIAO ESP32-C3 BLE Wearable
      (GPIO 19 button → GATT notify "1")
```

---

## ⚙️ How It Works

### Sender Flow
1. User taps the SOS button **or** presses the BLE wearable button.
2. App captures a high-accuracy GPS fix and writes `sos_requests/{sosId}` to Firestore.
3. **`onSOSCreated`** Cloud Function fires:
   - Filters users by `isAvailable=true`, `activeSOSId=null`, valid GPS, and FCM token.
   - Ranks up to **10 nearest** candidates by Haversine distance (≤ 50 km).
   - Sets `status = SEARCHING`, saves `candidateQueue`, FCM-notifies `candidateQueue[0]`.
   - Enqueues a **60-second Cloud Task** for automatic timeout.
4. Sender's screen shows live "Finding helpers…" status.

### Helper Flow
5. Helper receives an FCM push with **ACCEPT / DECLINE** action buttons.
6. **ACCEPT** → Firestore transaction sets `status = ACTIVE`, creates `sos_groups/{groupId}`, FCM-notifies sender.
7. **DECLINE or Timeout** → `performSequentialAdvance` moves `currentIndex` forward; if queue exhausted, SOS is marked `FAILED`.

### Post-Acceptance
8. A **6-hour group chat** opens between sender and helper.
9. Helper opens an external map to navigate to the sender's live GPS pin.
10. Either party marks the SOS **Resolved** → `status = COMPLETED`.
11. **`onSOSStatusChanged`** archives to `sos_history` and resets both users' availability flags.

---

## 📱 App Screenshots

<div align="center">

<table>
  <tr>
    <td align="center"><b>Login</b></td>
    <td align="center"><b>OTP Verification</b></td>
    <td align="center"><b>SOS Active</b></td>
  </tr>
  <tr>
    <td><img src="assets/screen_login.jpeg" width="190" alt="Login Screen"></td>
    <td><img src="assets/screen_otp.jpeg" width="190" alt="OTP Verification"></td>
    <td><img src="assets/screen_sos_active.jpeg" width="190" alt="SOS Active"></td>
  </tr>
  <tr>
    <td align="center"><b>Incoming Alert</b></td>
    <td align="center"><b>Group Chat</b></td>
    <td align="center"><b>User Profile</b></td>
  </tr>
  <tr>
    <td><img src="assets/screen_incoming_alert.jpeg" width="190" alt="Incoming SOS Alert"></td>
    <td><img src="assets/screen_chat.jpeg" width="190" alt="Emergency Group Chat"></td>
    <td><img src="assets/screen_profile.jpeg" width="190" alt="User Profile"></td>
  </tr>
  <tr>
    <td colspan="3" align="center"><b>BLE Device Pairing</b></td>
  </tr>
  <tr>
    <td colspan="3" align="center"><img src="assets/screen_ble_scan.jpeg" width="190" alt="BLE Scan"></td>
  </tr>
</table>

</div>

---

## 🔵 Guardian Device — BLE Wearable

The **Guardian Device** is a custom IoT wearable built with the XIAO ESP32-C3, disguised as a sport watch. Pressing the hidden button sends a BLE GATT notification to the paired phone, which silently triggers a full SOS alert — no unlocking or app interaction required.

<div align="center">

<table>
  <tr>
    <td align="center"><b>Physical Hardware</b></td>
    <td align="center"><b>Circuit Diagram (XIAO ESP32-C3)</b></td>
  </tr>
  <tr>
    <td><img src="assets/hardware_wearable.jpeg" width="320" alt="Guardian Device Wearable"></td>
    <td><img src="assets/hardware_circuit_diagram.jpeg" width="320" alt="XIAO ESP32-C3 Circuit Diagram"></td>
  </tr>
</table>

</div>

**Wiring:**
| Component | Connection |
|---|---|
| LiPo Battery (+) | BAT pin |
| LiPo Battery (−) | GND pin |
| Push Button (one leg) | GPIO 19 |
| Push Button (other leg) | GND |

### Arduino Firmware (`hardware_code/sos_warable.ino`)

```cpp
#include <BLE2902.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>

#define BUTTON_PIN 19   // GPIO pin connected to push button
#define Buzz       18   // Optional buzzer pin

BLEServer         *pServer         = NULL;
BLECharacteristic *pCharacteristic = NULL;
bool               deviceConnected = false;

// UUIDs must match the Flutter BleConnectionService constants
#define SERVICE_UUID        "12345678-1234-1234-1234-123456789abc"
#define CHARACTERISTIC_UUID "87654321-4321-4321-4321-cba987654321"

class MyServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *pServer) {
    deviceConnected = true;
    Serial.println("Device connected");
  }
  void onDisconnect(BLEServer *pServer) {
    deviceConnected = false;
    Serial.println("Device disconnected");
    BLEDevice::startAdvertising(); // restart so the phone can reconnect
  }
};

void setup() {
  Serial.begin(115200);
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  pinMode(Buzz, OUTPUT);

  BLEDevice::init("ESP32C3_BLE");
  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new MyServerCallbacks());

  BLEService *pService = pServer->createService(SERVICE_UUID);
  pCharacteristic = pService->createCharacteristic(
    CHARACTERISTIC_UUID,
    BLECharacteristic::PROPERTY_READ  |
    BLECharacteristic::PROPERTY_WRITE |
    BLECharacteristic::PROPERTY_NOTIFY|
    BLECharacteristic::PROPERTY_INDICATE
  );
  pCharacteristic->addDescriptor(new BLE2902());
  pService->start();

  BLEAdvertising *pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(false);
  pAdvertising->setMinPreferred(0x0);
  BLEDevice::startAdvertising();
  Serial.println("BLE server ready! Device name: ESP32C3_BLE");
}

int lastButtonState = HIGH;

void loop() {
  if (deviceConnected) {
    int buttonState = digitalRead(BUTTON_PIN); // LOW = pressed (INPUT_PULLUP)

    if (buttonState != lastButtonState) {
      lastButtonState = buttonState;
      if (buttonState == LOW) {   // button pressed
        pCharacteristic->setValue("1");
        pCharacteristic->notify();
        Serial.println("Button pressed — Sent: 1");
        digitalWrite(Buzz, HIGH);
      } else {                    // button released
        pCharacteristic->setValue("0");
        pCharacteristic->notify();
        Serial.println("Button released — Sent: 0");
        digitalWrite(Buzz, LOW);
      }
    }
  }
  delay(30); // debounce
}
```

> **How the app detects the trigger:** `BleConnectionService` subscribes to the GATT characteristic and fires `SosHardwareTrigger.triggerFromBleHardware()` whenever it receives the byte `"1"` (`0x31`) or raw `0x01`.

---

## 📁 Folder Structure

```
ss/
├── assets/                       # App screenshots & hardware images
├── hardware_code/
│   └── sos_warable.ino           # Arduino firmware for XIAO ESP32-C3
├── sos/                          # Flutter mobile application
│   └── lib/
│       ├── core/
│       │   ├── ble/              # BLE foreground-task handlers
│       │   ├── services/         # Singletons: FCM, BLE, Location, SOS*
│       │   ├── theme/            # Dark-mode design system (AppTheme)
│       │   └── widgets/          # Shared UI components
│       ├── features/
│       │   ├── auth/             # Login · Signup · OTP
│       │   ├── dashboard/        # Home screen
│       │   ├── sos/
│       │   │   ├── sender/       # SOS Sender view & controller
│       │   │   ├── helper/       # SOS Helper view & controller
│       │   │   └── incoming/     # Incoming alert modal
│       │   ├── chat/             # Emergency group chat
│       │   ├── alerts/           # Alert history & detail
│       │   ├── profile/          # User profile
│       │   └── settings/         # Settings (BLE pairing, permissions)
│       └── routes/               # GetX routing (AppPages, AppRoutes)
└── functions/                    # Firebase Cloud Functions (TypeScript)
    └── src/
        ├── triggers/             # Firestore document triggers
        ├── tasks/                # Cloud Task handlers (60 s timeout)
        ├── scheduled/            # Cron jobs (expiry, cleanup)
        └── utils/                # FCM, distance, queue helpers
```

---

## 🚀 Installation & Setup

### Prerequisites

- Flutter SDK ≥ 3.x
- Node.js ≥ 18 & Firebase CLI (`npm i -g firebase-tools`)
- A Firebase project with **Firestore**, **Auth (Phone)**, **FCM**, and **Cloud Tasks** enabled
- Physical Android device (API 21+) — location & BLE require real hardware
- Arduino IDE with ESP32 board support (for flashing the wearable)

### 1 · Clone

```bash
git clone https://github.com/<your-username>/sahaya-net.git
cd sahaya-net
```

### 2 · Configure Firebase

```bash
dart pub global activate flutterfire_cli
cd sos
flutterfire configure       # connects to your Firebase project
```

### 3 · Install Flutter dependencies

```bash
# inside /sos
flutter pub get
```

### 4 · Deploy Cloud Functions

```bash
cd ../functions
npm install
firebase deploy --only functions
```

### 5 · Flash the Wearable

Open `hardware_code/sos_warable.ino` in Arduino IDE, select **XIAO ESP32-C3**, and upload. Pair the device from the app's Settings → Guardian Device screen.

---

## ▶️ Running Locally

```bash
# from the /sos directory
flutter run
```

> **Note:** The app enforces portrait orientation and runs exclusively in dark mode. BLE pairing and GPS require a physical Android device.

---

## 🔮 Future Improvements

- [ ] **iOS support** — BLE & foreground service for iOS
- [ ] **Fake-call camouflage** — disguised UI to trigger SOS discreetly
- [ ] **Trusted contacts** — SMS fallback to pre-configured close contacts
- [ ] **Offline SOS** — GSM/SMS mode when internet is unavailable
- [ ] **Admin dashboard** — real-time web portal for monitoring active SOS events
- [ ] **In-app map** — live sender location on Google Maps / Mapbox
- [ ] **Multi-language support** — regional Indian language localisation
- [ ] **Helper rating system** — post-resolution feedback to improve reliability scores

---

## 🧠 Challenges & Key Decisions

| Challenge | Solution |
|---|---|
| Double-ACCEPT race condition | Firestore transaction guards on `status == SEARCHING` and `notificationStatus == NOTIFIED` |
| Timeout vs Decline collision | `currentIndex` stale-guard in `performSequentialAdvance` ensures only one writer advances the queue |
| BLE persistence after swipe-away | Device ID saved in `SharedPreferences`; foreground service auto-reconnects on boot |
| Location write cost vs accuracy | Rate-limited to ≥ 30 s elapsed **and** ≥ 15 m moved before each Firestore write |
| Background FCM when app is killed | `firebaseMessagingBackgroundHandler` isolate + `flutter_local_notifications` for actionable alerts |

---

<div align="center">
  <sub>Built with ❤️ as a Final Year Project &nbsp;·&nbsp; Sahaya-Net © 2026</sub>
</div>
