import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ble_provider.dart';
import '../ble/ble_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('DEVICE SETTINGS'),
        centerTitle: true,
      ),
      body: Consumer<BleProvider>(
        builder: (context, ble, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Hardware info card
              _SettingsSection(
                title: 'Hardware Information',
                children: [
                   _buildInfoRow('Device Name', ble.connectedDeviceName ?? 'Not Connected'),
                   _buildInfoRow('Board', 'ESP32-C3 SuperMini'),
                   _buildInfoRow('Display', '64x48 OLED (SSD1306)'),
                   _buildInfoRow('Protocol', 'Nordic UART Service'),
                ],
              ),
              const SizedBox(height: 24),

              // App Info
              _SettingsSection(
                title: 'App Configuration',
                children: [
                  _buildInfoRow('App Version', '1.0.0+1'),
                  _buildInfoRow('Service UUID', '6E400001-...'),
                ],
              ),
              const SizedBox(height: 40),

              // Danger zone
              if (ble.connectionState == BleConnectionState.connected)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await ble.disconnect();
                      // Navigation handled by main.dart listener
                    },
                    icon: const Icon(Icons.bluetooth_disabled),
                    label: const Text('DISCONNECT DEVICE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent.withOpacity(0.1),
                      foregroundColor: Colors.redAccent,
                      surfaceTintColor: Colors.transparent,
                      side: const BorderSide(color: Colors.redAccent, width: 1),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF8891B4), fontSize: 14)),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1F35).withOpacity(0.4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF2A3050)),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}
