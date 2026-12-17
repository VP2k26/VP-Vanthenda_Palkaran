import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'geo_distance.dart';
import 'locality_models.dart';
import 'location_service.dart';

/// Configurable geographic data provider interface.
/// Allows seamless swap from Overpass API prototype to a maintained
/// Supabase PostGIS locality dataset.
abstract class LocalityDataProvider {
  Future<List<LocalityItem>> fetchNearbyLocalities({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  });

  /// Optional street-level discovery near the confirmed shop address.
  Future<List<LocalityItem>> fetchNearbyStreets({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async =>
      const [];
}

/// Prototype Overpass API provider querying OpenStreetMap place nodes/ways/relations
/// within up to 5000 meters of the confirmed dairy coordinates.
///
/// Attribution: © OpenStreetMap contributors (ODbL).
class OverpassLocalityProvider implements LocalityDataProvider {
  OverpassLocalityProvider({
    http.Client? httpClient,
    Duration timeout = const Duration(seconds: 12),
    String endpoint = 'https://overpass.openstreetmap.fr/api/interpreter',
  })  : _httpClient = httpClient ?? http.Client(),
        _timeout = timeout,
        _endpoint = endpoint;

  final http.Client _httpClient;
  final Duration _timeout;
  final String _endpoint;

  static const Set<String> _supportedCategories = {
    'neighbourhood',
    'suburb',
    'quarter',
    'village',
    'hamlet',
    'locality',
  };

  static const List<String> _defaultMirrors = [
    'https://overpass.openstreetmap.fr/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  @override
  Future<List<LocalityItem>> fetchNearbyLocalities({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async {
    final clampedRadius = radiusMeters.clamp(500, 5000);
    final query = '''
[out:json][timeout:10];
(
  node["place"~"^(neighbourhood|suburb|quarter|village|hamlet|locality)\$"](around:$clampedRadius,$latitude,$longitude);
  way["place"~"^(neighbourhood|suburb|quarter|village|hamlet|locality)\$"](around:$clampedRadius,$latitude,$longitude);
);
out center tags;
''';

    final endpoints = _endpoint == 'https://overpass.openstreetmap.fr/api/interpreter'
        ? _defaultMirrors
        : [_endpoint];

    LocationFailure? lastFailure;
    for (final url in endpoints) {
      try {
        final resp = await _httpClient
            .post(
              Uri.parse(url),
              headers: {
                'Content-Type': 'application/x-www-form-urlencoded',
                'Accept': 'application/json',
                'User-Agent': 'VanthendaPaalkaran/1.0 (dairy-delivery-app)',
              },
              body: {'data': query},
            )
            .timeout(_timeout);

        if (resp.statusCode == 200 && resp.body.trimLeft().startsWith('{')) {
          return parseOverpassResponse(
            resp.body,
            originLat: latitude,
            originLng: longitude,
            maxRadiusMeters: clampedRadius.toDouble(),
          );
        }
        lastFailure = LocationFailure(
          LocationErrorType.unknown,
          'Overpass API returned ${resp.statusCode}',
        );
      } on TimeoutException {
        lastFailure = const LocationFailure(LocationErrorType.timeout);
      } on SocketException {
        lastFailure = const LocationFailure(LocationErrorType.networkUnavailable);
      } catch (e) {
        lastFailure = LocationFailure(LocationErrorType.unknown, e.toString());
      }
    }

    throw lastFailure ??
        const LocationFailure(LocationErrorType.unknown, 'Overpass failed');
  }

  @override
  Future<List<LocalityItem>> fetchNearbyStreets({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async {
    final clampedRadius = radiusMeters.clamp(500, 5000);
    final query = '''
[out:json][timeout:10];
way["highway"~"^(residential|tertiary|secondary|primary|unclassified|living_street)\$"]["name"](around:$clampedRadius,$latitude,$longitude);
out center tags;
''';

    final endpoints = _endpoint == 'https://overpass.openstreetmap.fr/api/interpreter'
        ? _defaultMirrors
        : [_endpoint];

    for (final url in endpoints) {
      try {
        final resp = await _httpClient
            .post(
              Uri.parse(url),
              headers: {
                'Content-Type': 'application/x-www-form-urlencoded',
                'Accept': 'application/json',
                'User-Agent': 'VanthendaPaalkaran/1.0 (dairy-delivery-app)',
              },
              body: {'data': query},
            )
            .timeout(_timeout);

        if (resp.statusCode == 200 && resp.body.trimLeft().startsWith('{')) {
          return parseOverpassStreetsResponse(
            resp.body,
            originLat: latitude,
            originLng: longitude,
            maxRadiusMeters: clampedRadius.toDouble(),
          );
        }
      } catch (_) {
        // Try next mirror
      }
    }
    return const [];
  }

  static List<LocalityItem> parseOverpassStreetsResponse(
    String rawJson, {
    required double originLat,
    required double originLng,
    double maxRadiusMeters = 5000.0,
  }) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final elements = decoded['elements'] as List<dynamic>? ?? const [];

    final byName = <String, LocalityItem>{};
    for (final raw in elements) {
      if (raw is! Map) continue;
      final el = Map<String, dynamic>.from(raw);
      final tags = el['tags'] is Map
          ? Map<String, dynamic>.from(el['tags'] as Map)
          : <String, dynamic>{};
      final name = (tags['name'] ?? tags['name:en'] ?? '').toString().trim();
      if (name.isEmpty) continue;

      final center = el['center'] is Map
          ? Map<String, dynamic>.from(el['center'] as Map)
          : null;
      final lat = (center?['lat'] as num?)?.toDouble();
      final lon = (center?['lon'] as num?)?.toDouble();
      if (lat == null || lon == null) continue;

      final dist = GeoDistance.distanceMeters(originLat, originLng, lat, lon);
      if (dist > maxRadiusMeters + 1.0) continue;

      final key = name.toLowerCase();
      final existing = byName[key];
      if (existing == null || dist < existing.distanceMeters) {
        final osmId = el['id']?.toString() ?? '${lat}_$lon';
        byName[key] = LocalityItem(
          id: 'osm:street:$osmId',
          name: name,
          placeType: 'street',
          latitude: lat,
          longitude: lon,
          distanceMeters: dist,
          source: 'osm_overpass_street',
        );
      }
    }

    final list = byName.values.toList()
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return list;
  }

  /// Parses Overpass JSON, computes straight-line distance, deduplicates by
  /// stable ID and close proximity (< 150m with same name), preserves distinct
  /// localities sharing the same name >= 150m apart, and sorts ascending.
  static List<LocalityItem> parseOverpassResponse(
    String rawJson, {
    required double originLat,
    required double originLng,
    double maxRadiusMeters = 5000.0,
  }) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final elements = decoded['elements'] as List<dynamic>? ?? const [];

    final byId = <String, LocalityItem>{};

    for (final raw in elements) {
      if (raw is! Map) continue;
      final el = Map<String, dynamic>.from(raw);
      final tags = el['tags'] is Map
          ? Map<String, dynamic>.from(el['tags'] as Map)
          : <String, dynamic>{};

      final name = (tags['name'] ?? tags['name:en'] ?? tags['name:ta'] ?? '')
          .toString()
          .trim();
      if (name.isEmpty) continue;

      final placeType = (tags['place'] ?? 'neighbourhood').toString().trim();
      if (!_supportedCategories.contains(placeType)) continue;

      double? lat = (el['lat'] as num?)?.toDouble();
      double? lon = (el['lon'] as num?)?.toDouble();
      if ((lat == null || lon == null) && el['center'] is Map) {
        final center = Map<String, dynamic>.from(el['center'] as Map);
        lat = (center['lat'] as num?)?.toDouble();
        lon = (center['lon'] as num?)?.toDouble();
      }
      if (lat == null || lon == null) continue;

      final dist = GeoDistance.distanceMeters(originLat, originLng, lat, lon);
      if (dist > maxRadiusMeters + 1.0) continue;

      final type = el['type']?.toString() ?? 'node';
      final osmId = el['id']?.toString() ?? '${lat}_$lon';
      final stableId = 'osm:$type:$osmId';

      byId[stableId] = LocalityItem(
        id: stableId,
        name: name,
        placeType: placeType,
        latitude: lat,
        longitude: lon,
        distanceMeters: dist,
        city: (tags['addr:city'] ?? tags['is_in:city'] ?? '').toString().trim(),
        state: (tags['addr:state'] ?? '').toString().trim(),
        pincode: (tags['addr:postcode'] ?? '').toString().trim(),
        source: 'osm_overpass',
      );
    }

    // Proximity deduplication: if two OSM elements (e.g. node + way) have the
    // exact same normalized name AND are within 150m of each other, keep the closer one.
    // Distinct localities sharing the same name >= 150m apart are preserved!
    final sorted = byId.values.toList()
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

    final deduplicated = <LocalityItem>[];
    for (final candidate in sorted) {
      final isDuplicateNear = deduplicated.any((existing) {
        if (existing.name.toLowerCase() != candidate.name.toLowerCase()) {
          return false;
        }
        final between = GeoDistance.distanceMeters(
          existing.latitude,
          existing.longitude,
          candidate.latitude,
          candidate.longitude,
        );
        return between < 150.0;
      });
      if (!isDuplicateNear) {
        deduplicated.add(candidate);
      }
    }

    return deduplicated;
  }
}
