import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ble/ble_service.dart';
import '../providers/ble_provider.dart';
import '../widgets/device_tile.dart';
import '../widgets/debug_panel.dart';
import 'home_screen.dart';
import 'root_screen.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final _ssidController = TextEditingController();
  final _passController = TextEditingController();
  bool _obscurePass = true;
  bool _wifiSent = false;

  @override
  void dispose() {
    _ssidController.dispose();
    _passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BleProvider>(
      builder: (context, ble, _) {
        final isConnected = ble.connectionState == BleConnectionState.connected;
        final isScanning = ble.connectionState == BleConnectionState.scanning;
        final isConnecting = ble.connectionState == BleConnectionState.connecting;

        return Scaffold(
          body: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    // App Bar
                    SliverAppBar(
                      pinned: true,
                      expandedHeight: 140,
                      backgroundColor: const Color(0xFF0A0D1C),
                      flexibleSpace: FlexibleSpaceBar(
                        title: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'SPECTRA',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 4,
                                color: Color(0xFF00E5FF),
                              ),
                            ),
                            Text(
                              'AI Smart Glasses Controller',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        centerTitle: true,
                      ),
                    ),

                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Status card
                            _StatusCard(state: ble.connectionState),
                            const SizedBox(height: 24),

                            // Error message
                            if (ble.errorMessage != null) ...[
                              _ErrorBanner(message: ble.errorMessage!),
                              const SizedBox(height: 16),
                            ],

                            // WiFi setup (post-connect)
                            if (isConnected) ...[
                              _WifiSetupCard(
                                ssidController: _ssidController,
                                passController: _passController,
                                obscurePass: _obscurePass,
                                wifiSent: _wifiSent,
                                onToggleObscure: () => setState(
                                    () => _obscurePass = !_obscurePass),
                                onSend: () async {
                                  if (_ssidController.text.isEmpty ||
                                      _passController.text.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Please enter SSID and password.')),
                                    );
                                    return;
                                  }
                                  final ok = await ble.sendWifiConfig(
                                    _ssidController.text.trim(),
                                    _passController.text.trim(),
                                  );
                                  setState(() => _wifiSent = ok);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(ok
                                            ? '✓ WiFi credentials sent!'
                                            : '✗ Send failed. Device not connected?'),
                                        backgroundColor:
                                            ok ? Colors.green[800] : Colors.red[800],
                                      ),
                                    );
                                  }
                                },
                                onContinue: () {
                                  if (context.mounted) {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(builder: (_) => const RootScreen()),
                                    );
                                  }
                                },
                              ),
                              const SizedBox(height: 24),
                            ],

                            // Scan section
                            if (!isConnected) ...[
                              Row(
                                children: [
                                  const Text(
                                    'Nearby Devices',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  AnimatedSwitcher(
                                    duration:
                                        const Duration(milliseconds: 300),
                                    child: isScanning
                                        ? const SizedBox(
                                            key: ValueKey('scanning'),
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Color(0xFF00E5FF)),
                                          )
                                        : TextButton.icon(
                                            key: const ValueKey('scan-btn'),
                                            onPressed: isConnecting
                                                ? null
                                                : ble.startScan,
                                            icon: const Icon(
                                                Icons.bluetooth_searching,
                                                size: 18),
                                            label: const Text('Scan'),
                                            style: TextButton.styleFrom(
                                              foregroundColor:
                                                  const Color(0xFF00E5FF),
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Device list
                    if (!isConnected)
                      ble.scanResults.isEmpty
                          ? SliverToBoxAdapter(
                              child: Center(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 40),
                                  child: Column(
                                    children: [
                                      Icon(Icons.bluetooth_disabled,
                                          color: Colors.white.withOpacity(0.2),
                                          size: 48),
                                      const SizedBox(height: 12),
                                      Text(
                                        isScanning
                                            ? 'Scanning...'
                                            : 'Tap Scan to find devices',
                                        style: const TextStyle(
                                            color: Color(0xFF8891B4)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (_, i) => DeviceTile(
                                  device: ble.scanResults[i],
                                  isConnecting: isConnecting,
                                ),
                                childCount: ble.scanResults.length,
                              ),
                            ),

                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  ],
                ),
              ),
              const DebugPanel(),
            ],
          ),
        );
      },
    );
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final BleConnectionState state;
  const _StatusCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (state) {
      BleConnectionState.scanning => ('Scanning…', const Color(0xFFFBBF24), Icons.radar),
      BleConnectionState.connecting => ('Connecting…', const Color(0xFF60A5FA), Icons.sync),
      BleConnectionState.connected => ('Connected', const Color(0xFF34D399), Icons.bluetooth_connected),
      BleConnectionState.disconnected => ('Disconnected', Colors.redAccent, Icons.bluetooth_disabled),
      BleConnectionState.error => ('Error', Colors.redAccent, Icons.error_outline),
      _ => ('Idle', const Color(0xFF8891B4), Icons.bluetooth),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _WifiSetupCard extends StatelessWidget {
  final TextEditingController ssidController;
  final TextEditingController passController;
  final bool obscurePass;
  final bool wifiSent;
  final VoidCallback onToggleObscure;
  final VoidCallback onSend;
  final VoidCallback onContinue;

  const _WifiSetupCard({
    required this.ssidController,
    required this.passController,
    required this.obscurePass,
    required this.wifiSent,
    required this.onToggleObscure,
    required this.onSend,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF34D399).withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.wifi, color: Color(0xFF34D399), size: 20),
              SizedBox(width: 8),
              Text(
                'WiFi Configuration',
                style: TextStyle(
                  color: Color(0xFF34D399),
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildField(
            controller: ssidController,
            label: 'WiFi SSID',
            icon: Icons.wifi_tethering,
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: passController,
            label: 'Password',
            icon: Icons.lock_outline,
            obscureText: obscurePass,
            suffixIcon: IconButton(
              icon: Icon(
                  obscurePass ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF8891B4),
                  size: 18),
              onPressed: onToggleObscure,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onSend,
                  icon: const Icon(Icons.send, size: 16),
                  label: const Text('Send to Glasses'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (wifiSent) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onContinue,
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: const Text('Continue'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF34D399),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle:
                          const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF8891B4)),
        prefixIcon: Icon(icon, color: const Color(0xFF8891B4), size: 18),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFF0D1121),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2A3050)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2A3050)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFF00E5FF), width: 1.5),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
