import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../models/navigation_step.dart';

/// Fetches turn-by-turn directions from free OpenStreetMap services (OSRM/Nominatim).
class DirectionsService {
  final Dio _dio;

  DirectionsService()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'User-Agent': 'Spectra-AI-Smart-Glasses-Controller' // Required for Nominatim
          },
        ));

  /// Returns a list of [NavigationStep] for the given origin and destination.
  ///
  /// [origin] and [destination] are 'lat,lon' strings or place names.
  Future<List<NavigationStep>> getDirections({
    required String origin,
    required String destination,
  }) async {
    try {
      // 1. Resolve coordinates
      final originCoords = await _resolveCoords(origin);
      final destCoords = await _resolveCoords(destination);

      // 2. Fetch Route from OSRM
      final response = await _dio.get(
        '${AppConfig.osrmBaseUrl}foot/${originCoords.lon},${originCoords.lat};${destCoords.lon},${destCoords.lat}',
        queryParameters: {
          'steps': 'true',
          'overview': 'false',
          'geometries': 'polyline',
          'annotations': 'false',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final code = data['code'] as String;

      if (code != 'Ok') {
        throw DirectionsException('OSRM Error: $code');
      }

      final routes = data['routes'] as List<dynamic>;
      if (routes.isEmpty) {
        throw DirectionsException('No route found.');
      }

      final legs = (routes[0] as Map<String, dynamic>)['legs'] as List<dynamic>;
      final steps = (legs[0] as Map<String, dynamic>)['steps'] as List<dynamic>;

      return steps.map((step) {
        final s = step as Map<String, dynamic>;
        final maneuver = s['maneuver'] as Map<String, dynamic>;
        final name = s['name'] as String? ?? '';
        final type = maneuver['type'] as String? ?? 'continue';
        final modifier = maneuver['modifier'] as String? ?? '';
        
        final instruction = _generateInstruction(type, modifier, name);
        final distanceValue = (s['distance'] as num?)?.toDouble() ?? 0.0;
        
        // Location (OSRM returns [lon, lat])
        final location = maneuver['location'] as List<dynamic>?;
        final lon = location != null && location.length >= 2 ? (location[0] as num).toDouble() : null;
        final lat = location != null && location.length >= 2 ? (location[1] as num).toDouble() : null;

        // Format distance
        String distanceText;
        if (distanceValue >= 1000) {
          distanceText = '${(distanceValue / 1000).toStringAsFixed(1)} km';
        } else {
          distanceText = '${distanceValue.round()} m';
        }

        return NavigationStep(
          instruction: instruction, 
          distance: distanceText,
          lat: lat,
          lon: lon,
        );
      }).toList();
    } on DioException catch (e) {
      throw DirectionsException('Network error: ${e.message}');
    }
  }

  /// Generates a human-readable instruction from OSRM maneuver data.
  String _generateInstruction(String type, String modifier, String name) {
    String modText = modifier.replaceAll('-', ' ');
    String streetText = name.isNotEmpty ? ' onto $name' : '';

    switch (type) {
      case 'depart':
        return 'Head ${modText.isNotEmpty ? modText : "forward"}$streetText';
      case 'arrive':
        return 'Arrive at destination';
      case 'turn':
        if (modifier == 'uturn') return 'Make a U-turn$streetText';
        return 'Turn $modText$streetText';
      case 'continue':
        return 'Continue straight$streetText';
      case 'new name':
        return 'Continue onto $name';
      case 'on ramp':
        return 'Take the ramp $modText$streetText';
      case 'off ramp':
        return 'Take the exit $modText$streetText';
      case 'end of road':
        return 'At the end of the road, turn $modText$streetText';
      case 'fork':
        return 'Take the fork $modText$streetText';
      case 'merge':
        return 'Merge $modText$streetText';
      case 'roundabout':
      case 'rotary':
        return 'Enter roundabout';
      case 'exit roundabout':
      case 'exit rotary':
        return 'Exit roundabout$streetText';
      default:
        if (modText.isNotEmpty) {
          if (modText == 'straight') return 'Continue straight$streetText';
          return 'Go $modText$streetText';
        }
        return 'Continue straight$streetText';
    }
  }

  /// Converts a place name to coordinates using Nominatim.
  Future<({double lat, double lon})> _geocode(String query, {double? biasLat, double? biasLon}) async {
    try {
      final queryParams = {
        'q': query,
        'format': 'json',
        'limit': 1,
      };

      // Add viewbox/bias if coordinates are provided
      if (biasLat != null && biasLon != null) {
        // Bias towards a ~50km box around the user
        final delta = 0.5; 
        queryParams['viewbox'] = '${biasLon - delta},${biasLat + delta},${biasLon + delta},${biasLat - delta}';
        queryParams['bounded'] = '0'; // Prefer viewbox but don't strictly limit
      }

      final response = await _dio.get(
        '${AppConfig.nominatimBaseUrl}search',
        queryParameters: queryParams,
      );

      final results = response.data as List<dynamic>;
      if (results.isEmpty) {
        throw DirectionsException('Location "$query" not found.');
      }

      final first = results[0] as Map<String, dynamic>;
      return (
        lat: double.parse(first['lat']),
        lon: double.parse(first['lon']),
      );
    } on DioException catch (e) {
      throw DirectionsException('Geocoding error: ${e.message}');
    }
  }

  /// Searches for places matching the query, biased by location.
  Future<List<Map<String, dynamic>>> searchPlaces(String query, {double? lat, double? lon}) async {
    try {
      final queryParams = {
        'q': query,
        'format': 'json',
        'limit': 5,
        'addressdetails': 1,
      };

      if (lat != null && lon != null) {
        final delta = 0.5;
        queryParams['viewbox'] = '${lon - delta},${lat + delta},${lon + delta},${lat - delta}';
      }

      final response = await _dio.get(
        '${AppConfig.nominatimBaseUrl}search',
        queryParameters: queryParams,
      );

      return (response.data as List<dynamic>).map((item) => item as Map<String, dynamic>).toList();
    } catch (e) {
      return [];
    }
  }

  /// Helper to check if string is 'lat,lon' or needs geocoding.
  Future<({double lat, double lon})> _resolveCoords(String text) async {
    final parts = text.split(',');
    if (parts.length == 2) {
      final lat = double.tryParse(parts[0].trim());
      final lon = double.tryParse(parts[1].trim());
      if (lat != null && lon != null) {
        return (lat: lat, lon: lon);
      }
    }
    return _geocode(text);
  }
}

class DirectionsException implements Exception {
  final String message;
  const DirectionsException(this.message);

  @override
  String toString() => message;
}
