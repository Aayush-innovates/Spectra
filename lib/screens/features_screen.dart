import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ble_provider.dart';
import '../ble/ble_protocol.dart';
import 'translation_screen.dart';
import 'navigation_screen.dart';

class FeaturesScreen extends StatelessWidget {
  const FeaturesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('FEATURES'),
        centerTitle: true,
      ),
      body: Consumer<BleProvider>(
        builder: (context, ble, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _FeatureCard(
                title: 'Live Translation',
                subtitle: 'Real-time voice-to-text translation on your glasses',
                icon: Icons.translate,
                color: const Color(0xFF00E5FF),
                isActive: ble.activeMode == AppMode.translation,
                onTap: () async {
                  await ble.sendMode(AppMode.translation);
                  if (context.mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TranslationScreen()),
                    );
                  }
                },
              ),
              const SizedBox(height: 16),
              _FeatureCard(
                title: 'Smart Navigation',
                subtitle: 'Turn-by-turn walking directions displayed on-lens',
                icon: Icons.navigation_outlined,
                color: const Color(0xFFA78BFA),
                isActive: ble.activeMode == AppMode.navigation,
                onTap: () async {
                  await ble.sendMode(AppMode.navigation);
                  if (context.mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const NavigationScreen()),
                    );
                  }
                },
              ),
              const SizedBox(height: 16),
              _FeatureCard(
                title: 'WiFi Config',
                subtitle: 'Update your glasses network settings',
                icon: Icons.wifi,
                color: const Color(0xFF34D399),
                onTap: () {
                  // Connection screen handles WiFi, but maybe we add a dedicated dialog here later
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('WiFi settings can be updated from the Connection screen.')),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F35).withOpacity(0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? color : color.withOpacity(0.2),
            width: isActive ? 2 : 1,
          ),
          boxShadow: isActive ? [
            BoxShadow(
              color: color.withOpacity(0.2),
              blurRadius: 15,
              spreadRadius: 2,
            )
          ] : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (isActive) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'ACTIVE',
                            style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF8891B4),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Color(0xFF2A3050), size: 14),
          ],
        ),
      ),
    );
  }
}
