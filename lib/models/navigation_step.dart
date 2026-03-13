/// A single step in a turn-by-turn navigation route.
class NavigationStep {
  final String instruction;
  final String distance;
  final double? lat;
  final double? lon;
  bool isCurrent;

  NavigationStep({
    required this.instruction,
    required this.distance,
    this.lat,
    this.lon,
    this.isCurrent = false,
  });

  /// Formats the step into the BLE command payload.
  String toNavCommand() => 'NAV:STEP=$instruction $distance';

  @override
  String toString() => '$instruction ($distance)';
}
