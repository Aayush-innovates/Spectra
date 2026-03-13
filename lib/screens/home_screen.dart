import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ble_provider.dart';
import '../ble/ble_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Relative path for the generated image stored in artifacts/assets
    // In a real app we'd use local assets, but here we'll use the generated one
    const heroImagePath = 'C:/Users/dell/.gemini/antigravity/brain/0f15375e-a67b-4a7c-976b-116bce7083ef/ai_glasses_hero_1773148768006.png';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Consumer<BleProvider>(
        builder: (context, ble, _) {
          return CustomScrollView(
            slivers: [
              // Hero Section
              SliverToBoxAdapter(
                child: Container(
                  height: 350,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      colors: [Color(0xFF1E264D), Colors.transparent],
                      center: Alignment(0, -0.2),
                      radius: 0.8,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Glasses Image
                      Positioned(
                        top: 40,
                        child: Hero(
                          tag: 'glasses_hero',
                          child: Image.file(
                            ble.getHeroImageFile(heroImagePath),
                            height: 220,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => 
                              Icon(Icons.smart_toy, size: 100, color: Color(0xFF00E5FF)),
                          ),
                        ),
                      ),
                      // Product Title
                      Positioned(
                        bottom: 40,
                        child: Column(
                          children: [
                            const Text(
                              'SPECTRA ONE',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 8,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ble.connectedDeviceName ?? 'AI-GLASSES-C3',
                              style: const TextStyle(
                                color: Color(0xFF00E5FF),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Status Dashboard
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _StatusIndicator(
                        label: 'CONNECTION',
                        value: ble.connectionState == BleConnectionState.connected ? 'Active' : 'Offline',
                        icon: Icons.bluetooth_connected,
                        color: const Color(0xFF00E5FF),
                      ),
                      _StatusIndicator(
                        label: 'SIGNAL',
                        value: '${ble.signalStrength}%',
                        icon: Icons.signal_cellular_alt,
                        color: const Color(0xFF60A5FA),
                      ),
                      _StatusIndicator(
                        label: 'BATTERY',
                        value: '85%', // Mock battery for now
                        icon: Icons.battery_charging_full,
                        color: const Color(0xFF34D399),
                      ),
                    ],
                  ),
                ),
              ),

              // Welcome Text
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 100),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1F35).withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFF2A3050)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ready to Experience?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Navigate to the Features tab to start translating voice in real-time or get turn-by-turn directions directly on your glasses.',
                          style: TextStyle(
                            color: Color(0xFF8891B4),
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatusIndicator({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 60,
          width: 60,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.3), width: 1.5),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF8891B4), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
