/// Central configuration for Spectra AI Smart Glasses app.
///
/// ⚠️  IMPORTANT: Replace [googleMapsApiKey] with your actual key before
/// running.  Get one at https://console.cloud.google.com/
class AppConfig {
  // ────────────────────────────────────────────
  // Google Maps / Directions API
  // ────────────────────────────────────────────
  static const String googleMapsApiKey = 'LEGACY_NOT_REQUIRED';

  // ────────────────────────────────────────────
  // Free Mapping Services (OSM/OSRM)
  // ────────────────────────────────────────────
  static const String osrmBaseUrl = 'https://router.project-osrm.org/route/v1/';
  static const String nominatimBaseUrl = 'https://nominatim.openstreetmap.org/';

  // ────────────────────────────────────────────
  // BLE — Nordic UART Service
  // ────────────────────────────────────────────
  static const String bleDeviceName = 'AI-Glasses-C3';

  static const String nusServiceUuid =
      '6e400001-b5a3-f393-e0a9-e50e24dcca9e';

  /// RX Characteristic — Phone ➜ ESP32
  static const String nusRxCharUuid =
      '6e400002-b5a3-f393-e0a9-e50e24dcca9e';

  /// TX Characteristic — ESP32 ➜ Phone
  static const String nusTxCharUuid =
      '6e400003-b5a3-f393-e0a9-e50e24dcca9e';

  // ────────────────────────────────────────────
  // Navigation
  // ────────────────────────────────────────────
  /// How often (seconds) the current nav step is re-sent to the glasses.
  static const int navSendIntervalSeconds = 5;
}
