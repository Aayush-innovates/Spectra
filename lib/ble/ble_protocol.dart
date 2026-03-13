/// BLE text-protocol command builder.
///
/// All commands are suffixed with '\n' to satisfy the ESP32 line-reader.
class BleProtocol {
  BleProtocol._();

  /// `WIFI:SSID=<ssid>;PASS=<pass>\n`
  static String buildWifiCommand(String ssid, String pass) =>
      'WIFI:SSID=$ssid;PASS=$pass\n';

  /// `MODE:TRANSLATION\n` or `MODE:NAVIGATION\n`
  static String buildModeCommand(AppMode mode) {
    switch (mode) {
      case AppMode.translation:
        return 'MODE:TRANSLATION\n';
      case AppMode.navigation:
        return 'MODE:NAVIGATION\n';
    }
  }

  /// `TRANS:LANG=<language>;TEXT=<text>\n`
  static String buildTransCommand(String language, String text) =>
      'TRANS:LANG=$language;TEXT=$text\n';

  /// `NAV:STEP=<stepText>\n`
  static String buildNavStepCommand(String stepText) =>
      'NAV:STEP=$stepText\n';
}

enum AppMode { translation, navigation }
