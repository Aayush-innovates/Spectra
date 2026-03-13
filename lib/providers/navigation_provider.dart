import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../config/api_config.dart';
import '../models/navigation_step.dart';
import '../services/directions_service.dart';
import '../providers/ble_provider.dart';

/// State management for Navigation Mode.
class NavigationProvider extends ChangeNotifier {
  final DirectionsService _directionsService = DirectionsService();

  // ── State ─────────────────────────────────────────────────────────────────

  List<NavigationStep> _steps = [];
  List<NavigationStep> get steps => List.unmodifiable(_steps);

  int _currentStepIndex = 0;
  int get currentStepIndex => _currentStepIndex;

  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> get searchResults => _searchResults;

  Position? _currentPosition;
  Position? get currentPosition => _currentPosition;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Timer? _navTimer;
  BleProvider? _bleProvider;
  StreamSubscription<Position>? _positionSubscription;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Searches for places matching the query, biased by current location.
  Future<void> search(String query) async {
    if (query.length < 3) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    // Refresh position if null
    if (_currentPosition == null) await updateCurrentPosition();

    _searchResults = await _directionsService.searchPlaces(
      query,
      lat: _currentPosition?.latitude,
      lon: _currentPosition?.longitude,
    );
    notifyListeners();
  }

  Future<void> updateCurrentPosition() async {
    try {
      _currentPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );
      notifyListeners();
    } catch (_) {}
  }

  /// Fetches directions and starts the periodic nav-step sender.
  Future<void> startNavigation({
    required String origin,
    required String destination,
    required BleProvider bleProvider,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _steps = [];
    _searchResults = []; // Clear search results on start
    _currentStepIndex = 0;
    _bleProvider = bleProvider;
    stopNavigation();
    notifyListeners();

    try {
      _steps = await _directionsService.getDirections(
        origin: origin,
        destination: destination,
      );
      if (_steps.isNotEmpty) {
        print('DEBUG: Successfully fetched ${_steps.length} steps to $destination');
        _steps[0].isCurrent = true;
        _startSendTimer();
        _startPositionTracking(); // Start auto-advance
      } else {
        print('DEBUG: Route fetched but no steps found.');
      }
    } on DirectionsException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Unexpected error: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void nextStep() {
    if (_currentStepIndex >= _steps.length - 1) return;
    _steps[_currentStepIndex].isCurrent = false;
    _currentStepIndex++;
    _steps[_currentStepIndex].isCurrent = true;
    _sendCurrentStep();
    notifyListeners();
  }

  void previousStep() {
    if (_currentStepIndex <= 0) return;
    _steps[_currentStepIndex].isCurrent = false;
    _currentStepIndex--;
    _steps[_currentStepIndex].isCurrent = true;
    _sendCurrentStep();
    notifyListeners();
  }

  void stopNavigation() {
    _navTimer?.cancel();
    _navTimer = null;
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  // ── GPS helper ─────────────────────────────────────────────────────────────

  void _startPositionTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // Update every 5 meters
      ),
    ).listen((Position position) {
      _currentPosition = position;
      _checkProximityAdvance(position);
      notifyListeners();
    });
  }

  void _checkProximityAdvance(Position userPos) {
    if (_steps.isEmpty || _currentStepIndex >= _steps.length - 1) return;

    // Check distance to the START of the NEXT step
    final targetStep = _steps[_currentStepIndex + 1];
    if (targetStep.lat == null || targetStep.lon == null) return;

    final distance = Geolocator.distanceBetween(
      userPos.latitude,
      userPos.longitude,
      targetStep.lat!,
      targetStep.lon!,
    );

    // If user is within 20 meters of the next waypoint, auto-advance
    if (distance < 20) {
      print('DEBUG: Auto-advancing to step ${_currentStepIndex + 1} (dist: ${distance.round()}m)');
      nextStep();
    }
  }

  /// Returns the current GPS position as 'lat,lng' string or throws.
  static Future<String> getCurrentLocationString() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission denied.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied. Enable it in Settings.');
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return '${pos.latitude},${pos.longitude}';
  }

  // ── Internal ───────────────────────────────────────────────────────────────

  void _startSendTimer() {
    _navTimer = Timer.periodic(
      Duration(seconds: AppConfig.navSendIntervalSeconds),
      (_) => _sendCurrentStep(),
    );
    _sendCurrentStep();
  }

  void _sendCurrentStep() {
    if (_steps.isEmpty || _bleProvider == null) return;
    final step = _steps[_currentStepIndex];
    _bleProvider!.sendNavStep('${step.instruction} ${step.distance}');
  }

  @override
  void dispose() {
    stopNavigation();
    super.dispose();
  }
}
