import 'dart:async';
import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../config/api_config.dart';

/// Connection state exposed to the UI.
enum BleConnectionState {
  idle,
  scanning,
  connecting,
  connected,
  disconnected,
  error,
}

/// Low-level BLE manager for the AI-Glasses-C3 device.
///
/// Responsibilities:
///  - Scan for nearby devices
///  - Connect to [AppConfig.bleDeviceName]
///  - Subscribe to TX notifications (ESP → Phone)
///  - Write to RX characteristic (Phone → ESP)
///  - Auto-reconnect up to [_maxReconnectAttempts] times
class BleService {
  static const int _maxReconnectAttempts = 3;

  BluetoothDevice? _device;
  BluetoothDevice? get connectedDevice => _device;
  BluetoothCharacteristic? _rxChar;
  BluetoothCharacteristic? _txChar;

  StreamSubscription<BluetoothConnectionState>? _connStateSub;
  StreamSubscription<List<int>>? _notifySub;
  StreamSubscription<List<ScanResult>>? _scanSub;

  int _reconnectAttempts = 0;
  bool _intentionalDisconnect = false;

  // ── Public state streams ──────────────────────────────────────────────────

  final _connectionStateController =
      StreamController<BleConnectionState>.broadcast();
  Stream<BleConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  final _scanResultsController =
      StreamController<List<ScanResult>>.broadcast();
  Stream<List<ScanResult>> get scanResultsStream =>
      _scanResultsController.stream;

  final _receivedMessageController = StreamController<String>.broadcast();
  Stream<String> get receivedMessageStream => _receivedMessageController.stream;

  // ── Scanning ─────────────────────────────────────────────────────────────

  Future<void> startScan() async {
    if (FlutterBluePlus.isScanningNow) return;

    _connectionStateController.add(BleConnectionState.scanning);

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 10),
      androidUsesFineLocation: true,
    );

    _scanSub?.cancel();
    _scanSub = FlutterBluePlus.onScanResults.listen((results) {
      _scanResultsController.add(results);
    });

    FlutterBluePlus.cancelWhenScanComplete(_scanSub!);

    await FlutterBluePlus.isScanning
        .where((scanning) => !scanning)
        .first
        .timeout(const Duration(seconds: 12), onTimeout: () => false);

    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(BleConnectionState.idle);
    }
  }

  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  // ── Connection ────────────────────────────────────────────────────────────

  Future<void> connectToDevice(BluetoothDevice device) async {
    _intentionalDisconnect = false;
    _reconnectAttempts = 0;
    _device = device;
    await _doConnect();
  }

  Future<void> _doConnect() async {
    if (_device == null) return;

    _connectionStateController.add(BleConnectionState.connecting);

    try {
      await _device!.connect(
        timeout: const Duration(seconds: 15),
        autoConnect: false,
      );
    } catch (e) {
      _onConnectionError(e);
      return;
    }

    // Listen for connection-state changes (handles unexpected disconnects).
    _connStateSub?.cancel();
    _connStateSub =
        _device!.connectionState.listen(_handleConnectionStateChange);

    await _discoverServices();
  }

  void _handleConnectionStateChange(BluetoothConnectionState state) {
    if (state == BluetoothConnectionState.disconnected) {
      if (_intentionalDisconnect) {
        _connectionStateController.add(BleConnectionState.disconnected);
        return;
      }
      // Attempt auto-reconnect.
      if (_reconnectAttempts < _maxReconnectAttempts) {
        _reconnectAttempts++;
        final delay = Duration(seconds: _reconnectAttempts * 2);
        Future.delayed(delay, _doConnect);
      } else {
        _connectionStateController.add(BleConnectionState.disconnected);
      }
    }
  }

  Future<void> _discoverServices() async {
    if (_device == null) return;

    try {
      final services = await _device!.discoverServices();
      for (final service in services) {
        if (service.uuid.str128.toLowerCase() ==
            AppConfig.nusServiceUuid.toLowerCase()) {
          for (final char in service.characteristics) {
            final uuid = char.uuid.str128.toLowerCase();
            if (uuid == AppConfig.nusRxCharUuid.toLowerCase()) {
              _rxChar = char;
            } else if (uuid == AppConfig.nusTxCharUuid.toLowerCase()) {
              _txChar = char;
            }
          }
          break;
        }
      }

      if (_txChar != null) {
        await _txChar!.setNotifyValue(true);
        _notifySub?.cancel();
        _notifySub = _txChar!.onValueReceived.listen(_onDataReceived);
      }

      _connectionStateController.add(BleConnectionState.connected);
      _reconnectAttempts = 0;
    } catch (e) {
      _onConnectionError(e);
    }
  }

  void _onDataReceived(List<int> data) {
    try {
      final message = utf8.decode(data).trim();
      if (message.isNotEmpty) {
        _receivedMessageController.add(message);
      }
    } catch (_) {}
  }

  // ── Sending data ──────────────────────────────────────────────────────────

  /// Writes [command] to the RX characteristic of the ESP32.
  Future<bool> sendCommand(String command) async {
    if (_rxChar == null) return false;
    try {
      final bytes = utf8.encode(command);
      await _rxChar!.write(bytes, withoutResponse: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Disconnect ────────────────────────────────────────────────────────────

  Future<void> disconnect() async {
    _intentionalDisconnect = true;
    _connStateSub?.cancel();
    _notifySub?.cancel();
    await _device?.disconnect();
    _rxChar = null;
    _txChar = null;
    _device = null;
    _connectionStateController.add(BleConnectionState.disconnected);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _onConnectionError(Object e) {
    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(BleConnectionState.error);
    }
  }

  bool get isConnected =>
      _device?.isConnected == true && _rxChar != null;

  void dispose() {
    _connStateSub?.cancel();
    _notifySub?.cancel();
    _scanSub?.cancel();
    _connectionStateController.close();
    _scanResultsController.close();
    _receivedMessageController.close();
  }
}
