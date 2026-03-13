import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Represents a discovered BLE device shown in the scan list.
class DeviceModel {
  final BluetoothDevice device;
  final String name;
  final int rssi;

  const DeviceModel({
    required this.device,
    required this.name,
    required this.rssi,
  });

  String get id => device.remoteId.str;

  /// Signal quality as 0–4 bars (4 = best).
  int get signalBars {
    if (rssi >= -60) return 4;
    if (rssi >= -70) return 3;
    if (rssi >= -80) return 2;
    if (rssi >= -90) return 1;
    return 0;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
