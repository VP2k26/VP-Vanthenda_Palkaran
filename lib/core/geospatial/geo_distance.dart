import 'dart:math' as math;

/// Reusable straight-line (Haversine) geographic distance utilities.
///
/// NOTE: All calculations represent straight-line ("as the crow flies")
/// geographic distance on WGS84, NOT road travel distance.
class GeoDistance {
  const GeoDistance._();

  static const double _earthRadiusMeters = 6371000.0;
  static const double maxDeliveryRadiusKm = 5.0;
  static const double maxDeliveryRadiusMeters = 5000.0;

  /// Returns straight-line distance in meters between two WGS84 coordinates.
  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  /// Returns straight-line distance in kilometers.
  static double distanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    return distanceMeters(lat1, lng1, lat2, lng2) / 1000.0;
  }

  /// Returns `true` if ([targetLat], [targetLng]) is within [radiusKm]
  /// (inclusive of the exact boundary, with 1m floating-point tolerance).
  static bool isWithinRadiusKm({
    required double originLat,
    required double originLng,
    required double targetLat,
    required double targetLng,
    required double radiusKm,
  }) {
    final meters = distanceMeters(originLat, originLng, targetLat, targetLng);
    return meters <= (radiusKm * 1000.0) + 1.0;
  }

  /// Formats meters cleanly as `0.3 km` or `4.8 km`.
  static String formatKm(double meters) {
    final km = meters / 1000.0;
    return '${km.toStringAsFixed(1)} km';
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
}
