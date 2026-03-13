# Spectra — AI Smart Glasses Flutter App

A production-quality Flutter controller app for **AI Smart Glasses** built on the **ESP32-C3 SuperMini** with a 64×48 OLED display. Communicates via Bluetooth Low Energy (BLE) using the Nordic UART Service (NUS) profile.

---

## Features

| Feature | Description |
|---|---|
| 🔵 BLE Scanning & Connection | Auto-discover and connect to `AI-Glasses-C3` |
| 🔄 Auto-Reconnect | 3 retry attempts with exponential back-off |
| 📶 WiFi Setup | Send SSID/password to glasses over BLE |
| 🌍 Translation Mode | Voice → Text → BLE, with history log |
| 🗺️ Navigation Mode | Google Maps directions sent step-by-step |
| 🐛 Debug Panel | Collapsible panel showing BLE command log |

---

## Project Structure

```
lib/
├── main.dart
├── config/
│    └── api_config.dart          ← API key + BLE UUIDs
├── models/
│    ├── device_model.dart
│    ├── navigation_step.dart
│    └── translation_history.dart
├── ble/
│    ├── ble_protocol.dart        ← Command builders
│    └── ble_service.dart         ← BLE engine
├── services/
│    ├── directions_service.dart  ← Google Maps API
│    └── speech_service.dart      ← STT wrapper
├── providers/
│    ├── ble_provider.dart
│    └── navigation_provider.dart
├── screens/
│    ├── connection_screen.dart
│    ├── home_screen.dart
│    ├── translation_screen.dart
│    └── navigation_screen.dart
└── widgets/
     ├── device_tile.dart
     ├── mode_button.dart
     └── debug_panel.dart
```

---

## Setup

### 1. Google Maps API Key

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Enable **Directions API**
3. Create an API key
4. Open `lib/config/api_config.dart` and replace:

```dart
static const String googleMapsApiKey = 'YOUR_GOOGLE_MAPS_API_KEY_HERE';
```

### 2. Flutter Dependencies

```bash
flutter pub get
```

### 3. Run on Android Device

```bash
flutter run
```

> ⚠️ Must run on a **physical Android device** — BLE and microphone do not work on emulators.

---

## BLE Protocol Reference

| Command | Format | Example |
|---|---|---|
| WiFi Setup | `WIFI:SSID=<ssid>;PASS=<pass>` | `WIFI:SSID=Home;PASS=12345678` |
| Set Mode | `MODE:<MODE>` | `MODE:TRANSLATION` |
| Translation | `TRANS:LANG=<lang>;TEXT=<text>` | `TRANS:LANG=German;TEXT=Hello` |
| Nav Step | `NAV:STEP=<instruction>` | `NAV:STEP=Turn Right in 50m` |

All commands are newline-terminated (`\n`).

### BLE UUIDs (Nordic UART Service)

| | UUID |
|---|---|
| Service | `6e400001-b5a3-f393-e0a9-e50e24dcca9e` |
| RX (Phone → ESP) | `6e400002-b5a3-f393-e0a9-e50e24dcca9e` |
| TX (ESP → Phone) | `6e400003-b5a3-f393-e0a9-e50e24dcca9e` |

---

## Testing the App

### BLE Pairing with ESP32-C3
1. Power on your AI-Glasses-C3 device
2. Open Spectra → tap **Scan**
3. Look for `AI-Glasses-C3` (highlighted in cyan)
4. Tap **Connect** → enter your WiFi credentials → tap **Send to Glasses**
5. Tap **Continue** to go to the Home screen

### Testing Translation Mode
1. From Home, tap **Translation Mode**
2. Select target language (e.g. German)
3. Tap the mic button → speak a sentence
4. Watch the Debug Panel: `TRANS:LANG=German;TEXT=your text`
5. The glasses OLED will display the translated text

### Testing Navigation Mode
1. From Home, tap **Navigation Mode**
2. Enter a start location (or tap the GPS icon for current location)
3. Enter a destination
4. Tap **Get Directions**
5. Watch steps appear — current step is highlighted in purple
6. Every 5 seconds, `NAV:STEP=...` is sent to the glasses over BLE

---

## Android Permissions Required

- `BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT` (API 31+)
- `ACCESS_FINE_LOCATION` (for BLE scanning)
- `RECORD_AUDIO` (microphone / speech recognition)
- `INTERNET` (Google Maps API)

---

## Requirements

- Flutter 3.x (stable)
- Android 5.0+ (API 21) — BLE minimum
- Physical Android device with Bluetooth 4.0+
