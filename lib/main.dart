import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import 'providers/ble_provider.dart';
import 'providers/navigation_provider.dart';
import 'ble/ble_service.dart';
import 'screens/connection_screen.dart';
import 'screens/root_screen.dart';
import 'widgets/debug_panel.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Request required permissions before the app starts
  await _requestPermissions();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BleProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
      ],
      child: const SpectraApp(),
    ),
  );
}

Future<void> _requestPermissions() async {
  await [
    Permission.bluetooth,
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
    Permission.locationWhenInUse,
    Permission.microphone,
  ].request();
}

class SpectraApp extends StatelessWidget {
  const SpectraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spectra — AI Smart Glasses',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      builder: (context, child) {
        return DisconnectionListener(child: child!);
      },
      home: const ConnectionScreen(),
    );
  }

  ThemeData _buildTheme() {
    const background = Color(0xFF080B18);
    const surface = Color(0xFF0A0D1C);
    const primary = Color(0xFF00E5FF);

    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.dark(
        primary: primary,
        secondary: const Color(0xFFA78BFA),
        surface: surface,
        error: Colors.redAccent,
      ),
      textTheme: GoogleFonts.outfitTextTheme(base.textTheme).apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: GoogleFonts.outfit(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1A1F35),
        contentTextStyle: GoogleFonts.outfit(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      tabBarTheme: const TabBarThemeData(
        indicatorColor: primary,
        labelColor: primary,
        unselectedLabelColor: Color(0xFF8891B4),
      ),
    );
  }
}

/// Listens to [BleProvider] and redirects to root when disconnected.
class DisconnectionListener extends StatefulWidget {
  final Widget child;
  const DisconnectionListener({super.key, required this.child});

  @override
  State<DisconnectionListener> createState() => _DisconnectionListenerState();
}

class _DisconnectionListenerState extends State<DisconnectionListener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ble = Provider.of<BleProvider>(context, listen: false);
      ble.addListener(_handleDisconnect);

    });
  }

  void _handleDisconnect() {
    if (!mounted) return;
    final ble = Provider.of<BleProvider>(context, listen: false);
    if (ble.connectionState == BleConnectionState.disconnected ||
        ble.connectionState == BleConnectionState.error) {
      // Return to the first screen (ConnectionScreen)
      navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
