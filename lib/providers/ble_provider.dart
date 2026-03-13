import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../ble/ble_service.dart';
import '../ble/ble_protocol.dart';
import '../models/device_model.dart';

/// Manages BLE state exposed to the UI via Provider.
class BleProvider extends ChangeNotifier {
  final BleService _bleService = BleService();

  // ── State ────────────────────────────────────────────────────────────────

  BleConnectionState _connectionState = BleConnectionState.idle;
  BleConnectionState get connectionState => _connectionState;

  List<DeviceModel> _scanResults = [];
  List<DeviceModel> get scanResults => List.unmodifiable(_scanResults);

  final List<String> _commandLog = [];
  List<String> get commandLog => List.unmodifiable(_commandLog);

  final List<String> _receivedMessages = [];
  List<String> get receivedMessages => List.unmodifiable(_receivedMessages);

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  AppMode _activeMode = AppMode.translation;
  AppMode get activeMode => _activeMode;

  StreamSubscription<BleConnectionState>? _connStateSub;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<String>? _receivedSub;

  BleProvider() {
    _connStateSub =
        _bleService.connectionStateStream.listen(_onConnectionState);
    _scanSub = _bleService.scanResultsStream.listen(_onScanResults);
    _receivedSub = _bleService.receivedMessageStream.listen(_onReceived);
  }

  // ── BLE Actions ───────────────────────────────────────────────────────────

  Future<void> startScan() async {
    _errorMessage = null;
    _scanResults = [];
    notifyListeners();
    try {
      await _bleService.startScan();
    } catch (e) {
      _errorMessage = 'Scan failed: $e';
      notifyListeners();
    }
  }

  Future<void> connectToDevice(DeviceModel model) async {
    _errorMessage = null;
    notifyListeners();
    try {
      await _bleService.connectToDevice(model.device);
    } catch (e) {
      _errorMessage = 'Connection failed: $e';
      notifyListeners();
    }
  }

  Future<void> disconnect() => _bleService.disconnect();

  Future<bool> sendWifiConfig(String ssid, String pass) {
    final cmd = BleProtocol.buildWifiCommand(ssid, pass);
    return _send(cmd);
  }

  Future<bool> sendMode(AppMode mode) async {
    final cmd = BleProtocol.buildModeCommand(mode);
    final ok = await _send(cmd);
    if (ok) {
      _activeMode = mode;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> sendTranslation(String language, String text) {
    final cmd = BleProtocol.buildTransCommand(language, text);
    return _send(cmd);
  }

  Future<bool> sendNavStep(String stepText) {
    final cmd = BleProtocol.buildNavStepCommand(stepText);
    return _send(cmd);
  }

  Future<bool> _send(String command) async {
    final ok = await _bleService.sendCommand(command);
    _commandLog.insert(0, command.trim());
    if (_commandLog.length > 50) _commandLog.removeLast();
    notifyListeners();
    return ok;
  }

  // ── Stream Listeners ──────────────────────────────────────────────────────

  void _onConnectionState(BleConnectionState state) {
    _connectionState = state;
    notifyListeners();
  }

  void _onScanResults(List<ScanResult> results) {
    _scanResults = results.map((r) {
      final name = r.device.platformName.isNotEmpty
          ? r.device.platformName
          : r.advertisementData.advName.isNotEmpty
              ? r.advertisementData.advName
              : 'Unknown (${r.device.remoteId.str.substring(0, 8)})';
      return DeviceModel(
        device: r.device,
        name: name,
        rssi: r.rssi,
      );
    }).toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
    notifyListeners();
  }

  void _onReceived(String message) {
    _receivedMessages.insert(0, message);
    if (_receivedMessages.length > 50) _receivedMessages.removeLast();
    notifyListeners();
  }

  bool get isConnected => _bleService.isConnected;

  String? get connectedDeviceName => _bleService.connectedDevice?.platformName;

  // Mock values for UI demo
  int get signalStrength => 92;
  int get batteryLevel => 85;

  File getHeroImageFile(String path) {
    return File(path);
  }

  @override
  void dispose() {
    _connStateSub?.cancel();
    _scanSub?.cancel();
    _receivedSub?.cancel();
    _bleService.dispose();
    super.dispose();
  }
}
