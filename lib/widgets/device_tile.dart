import 'package:flutter/material.dart';

import '../models/device_model.dart';
import '../providers/ble_provider.dart';
import '../ble/ble_service.dart';
import 'package:provider/provider.dart';

class DeviceTile extends StatelessWidget {
  final DeviceModel device;
  final bool isConnecting;

  const DeviceTile({
    super.key,
    required this.device,
    this.isConnecting = false,
  });

  @override
  Widget build(BuildContext context) {
    final ble = context.read<BleProvider>();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isTarget
              ? const Color(0xFF00E5FF)
              : const Color(0xFF2A3050),
          width: _isTarget ? 1.5 : 1,
        ),
        boxShadow: _isTarget
            ? [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withOpacity(0.15),
                  blurRadius: 12,
                  spreadRadius: 1,
                )
              ]
            : null,
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: _buildSignalIcon(),
        title: Text(
          device.name,
          style: TextStyle(
            color: _isTarget
                ? const Color(0xFF00E5FF)
                : Colors.white,
            fontWeight:
                _isTarget ? FontWeight.w700 : FontWeight.w500,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          '${device.id}  •  ${device.rssi} dBm',
          style: const TextStyle(color: Color(0xFF8891B4), fontSize: 12),
        ),
        trailing: isConnecting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF00E5FF),
                ),
              )
            : ElevatedButton(
                onPressed: () => ble.connectToDevice(device),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isTarget
                      ? const Color(0xFF00E5FF)
                      : const Color(0xFF2A3050),
                  foregroundColor:
                      _isTarget ? Colors.black : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  textStyle: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
                child: const Text('Connect'),
              ),
      ),
    );
  }

  bool get _isTarget => device.name.contains('AI-Glasses');

  Widget _buildSignalIcon() {
    final bars = device.signalBars;
    final color =
        bars >= 3 ? const Color(0xFF00E5FF) : bars == 2 ? Colors.amber : Colors.redAccent;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        bars >= 3
            ? Icons.signal_wifi_4_bar
            : bars == 2
                ? Icons.network_wifi_2_bar
                : Icons.signal_wifi_bad,
        color: color,
        size: 22,
      ),
    );
  }
}
