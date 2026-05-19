import 'dart:math' as math;

/// Agent discovery radius for low-bandwidth matching (Sudan / peri-urban).
/// Tune per ops policy (5–10 km).
class AgentDiscoveryGeofence {
  AgentDiscoveryGeofence._();

  static const double minRadiusKm = 5.0;
  static const double maxRadiusKm = 10.0;

  /// Default midpoint used when the backend does not supply a per-zone radius.
  static const double defaultRadiusKm = 7.5;

  static double meters(double km) => km * 1000.0;

  static double haversineMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earth = 6371000.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earth * c;
  }

  static double _rad(double deg) => deg * math.pi / 180.0;

  /// Whether [pointLat]/[pointLon] lies within [radiusKm] of the anchor.
  static bool isWithinRadiusKm({
    required double anchorLat,
    required double anchorLon,
    required double pointLat,
    required double pointLon,
    double radiusKm = defaultRadiusKm,
  }) {
    final clamped = radiusKm.clamp(minRadiusKm, maxRadiusKm);
    return haversineMeters(anchorLat, anchorLon, pointLat, pointLon) <=
        meters(clamped);
  }
}
