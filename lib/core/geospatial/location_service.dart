import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart' as gc;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'locality_models.dart';

enum LocationErrorType {
  gpsDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
  timeout,
  networkUnavailable,
  notFound,
  unknown,
}

class LocationFailure implements Exception {
  const LocationFailure(this.type, [this.detail]);
  final LocationErrorType type;
  final String? detail;

  @override
  String toString() => 'LocationFailure($type${detail != null ? ': $detail' : ''})';
}

class GpsFixResult {
  const GpsFixResult({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;

  bool get isLowAccuracy => accuracyMeters > 150.0;
}

/// Abstracted location & geocoding service for testability and clean error handling.
class LocationService {
  LocationService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  static const Duration _gpsTimeout = Duration(seconds: 12);
  static const Duration _networkTimeout = Duration(seconds: 10);

  /// Requests location permission only when called and returns the current GPS fix.
  Future<GpsFixResult> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationFailure(LocationErrorType.gpsDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationFailure(LocationErrorType.permissionDenied);
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationFailure(LocationErrorType.permissionPermanentlyDenied);
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _gpsTimeout,
        ),
      );
      return GpsFixResult(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy,
      );
    } on TimeoutException {
      throw const LocationFailure(LocationErrorType.timeout);
    } on LocationServiceDisabledException {
      throw const LocationFailure(LocationErrorType.gpsDisabled);
    } on PermissionDeniedException {
      throw const LocationFailure(LocationErrorType.permissionDenied);
    } catch (e) {
      throw LocationFailure(LocationErrorType.unknown, e.toString());
    }
  }

  /// Reverse-geocodes coordinates to structured shop address fields.
  /// Selects the most complete placemark (avoiding Plus Codes / "Unnamed Road")
  /// and enriches with OpenStreetMap Nominatim when street/sub-locality are missing.
  Future<ShopLocationAddress> reverseGeocode(
    double latitude,
    double longitude, {
    bool isLowAccuracy = false,
    int? requestId,
  }) async {
    if (kDebugMode) {
      debugPrint('[GEOCODING] Request started (req=${requestId ?? '-'})');
    }

    ShopLocationAddress? platformBest;
    try {
      final placemarks = await gc.Geocoding()
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(_networkTimeout);
      if (placemarks.isNotEmpty) {
        platformBest = _pickBestPlacemark(
          placemarks,
          latitude: latitude,
          longitude: longitude,
          isLowAccuracy: isLowAccuracy,
        );
      }
    } catch (_) {
      // Fall through to Nominatim reverse geocode
    }

    // Prefer OpenStreetMap Nominatim for precise street, door & neighbourhood
    // matching the exact OpenStreetMap pin; fall back to platform geocoder.
    try {
      final nominatim = await _nominatimReverseGeocode(
        latitude,
        longitude,
        isLowAccuracy: isLowAccuracy,
        requestId: requestId,
      );
      if (nominatim.formattedAddress.isNotEmpty &&
          !_looksLikeRawCoords(nominatim.formattedAddress)) {
        if (kDebugMode) {
          debugPrint(
            '[GEOCODING] Address formatted (req=${requestId ?? '-'}, source=nominatim)',
          );
        }
        return nominatim;
      }
      if (platformBest != null) return platformBest;
      return nominatim;
    } on LocationFailure {
      if (platformBest != null) return platformBest;
      rethrow;
    }
  }

  static bool _isNoiseComponent(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return true;
    final lower = s.toLowerCase();
    if (lower == 'unnamed road' || lower == 'unnamed') return true;
    // Plus Codes like "375H+8Q"
    if (RegExp(r'^[A-Z0-9]{4,8}\+[A-Z0-9]{2,4}$', caseSensitive: false)
        .hasMatch(s)) {
      return true;
    }
    return false;
  }

  static bool _looksLikeRawCoords(String value) {
    return RegExp(r'^-?\d+\.\d+,\s*-?\d+\.\d+$').hasMatch(value.trim());
  }

  static ShopLocationAddress? _pickBestPlacemark(
    List<gc.Placemark> placemarks, {
    required double latitude,
    required double longitude,
    required bool isLowAccuracy,
  }) {
    gc.Placemark? best;
    var bestScore = -1;

    for (final p in placemarks) {
      var score = 0;
      if (!_isNoiseComponent(p.subThoroughfare ?? '')) score += 2;
      if (!_isNoiseComponent(p.thoroughfare ?? '') ||
          !_isNoiseComponent(p.street ?? '')) {
        score += 3;
      }
      if (!_isNoiseComponent(p.subLocality ?? '')) score += 3;
      if (!_isNoiseComponent(p.locality ?? '')) score += 2;
      if (!_isNoiseComponent(p.postalCode ?? '')) score += 2;
      if (!_isNoiseComponent(p.administrativeArea ?? '')) score += 1;
      if (score > bestScore) {
        bestScore = score;
        best = p;
      }
    }

    if (best == null || bestScore <= 0) return null;

    final door = (best.subThoroughfare ?? '').trim();
    final streetRaw = (best.thoroughfare ?? best.street ?? '').trim();
    final street = _isNoiseComponent(streetRaw)
        ? (_isNoiseComponent(best.name ?? '') ? '' : (best.name ?? '').trim())
        : streetRaw;
    final subLocality = _isNoiseComponent(best.subLocality ?? '')
        ? ''
        : (best.subLocality ?? '').trim();
    final locality = _isNoiseComponent(best.locality ?? '')
        ? (_isNoiseComponent(best.subAdministrativeArea ?? '')
            ? ''
            : (best.subAdministrativeArea ?? '').trim())
        : (best.locality ?? '').trim();
    final state = (best.administrativeArea ?? '').trim();
    final postal = (best.postalCode ?? '').trim();

    final formatted = formatAddressParts([
      if (door.isNotEmpty && street.isNotEmpty && !street.startsWith(door))
        '$door, $street'
      else if (street.isNotEmpty)
        street
      else if (door.isNotEmpty)
        door,
      subLocality,
      locality,
      state,
      postal,
    ]);

    if (formatted.isEmpty) return null;

    return ShopLocationAddress(
      formattedAddress: formatted,
      locality: subLocality.isNotEmpty ? subLocality : locality,
      city: locality,
      state: state,
      pincode: postal,
      latitude: latitude,
      longitude: longitude,
      isLowAccuracy: isLowAccuracy,
    );
  }

  /// Joins non-empty address components while removing case-insensitive
  /// duplicates (preserving order).
  static String formatAddressParts(List<String> rawParts) {
    final seen = <String>{};
    final result = <String>[];
    for (final part in rawParts) {
      final clean = part.trim();
      if (clean.isEmpty || _isNoiseComponent(clean)) continue;
      final key = clean.toLowerCase();
      if (seen.add(key)) {
        result.add(clean);
      }
    }
    return result.join(', ');
  }

  Future<ShopLocationAddress> _nominatimReverseGeocode(
    double latitude,
    double longitude, {
    bool isLowAccuracy = false,
    int? requestId,
  }) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'addressdetails': '1',
      });
      final resp = await _httpClient
          .get(
            uri,
            headers: {'User-Agent': 'VanthendaPaalkaran/1.0 (dairy-app)'},
          )
          .timeout(_networkTimeout);
      if (resp.statusCode == 200) {
        if (kDebugMode) {
          debugPrint(
            '[GEOCODING] Response received (req=${requestId ?? '-'}, source=nominatim)',
          );
        }
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final addr = data['address'] as Map<String, dynamic>? ?? {};
        final house = (addr['house_number'] ?? '').toString().trim();
        final road = (addr['road'] ?? addr['pedestrian'] ?? '').toString().trim();
        final locality =
            (addr['neighbourhood'] ??
                    addr['suburb'] ??
                    addr['quarter'] ??
                    addr['village'] ??
                    addr['hamlet'] ??
                    '')
                .toString()
                .trim();
        final city =
            (addr['city'] ??
                    addr['town'] ??
                    addr['municipality'] ??
                    addr['state_district'] ??
                    '')
                .toString()
                .trim();
        final state = (addr['state'] ?? '').toString().trim();
        final pincode = (addr['postcode'] ?? '').toString().trim();
        final structured = formatAddressParts([
          if (house.isNotEmpty && road.isNotEmpty)
            '$house, $road'
          else if (road.isNotEmpty)
            road
          else if (house.isNotEmpty)
            house,
          locality,
          city,
          state,
          pincode,
        ]);
        final display = (data['display_name'] ?? '').toString().trim();
        final finalFormatted = structured.isNotEmpty
            ? structured
            : (display.isNotEmpty
                ? display
                : '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}');
        return ShopLocationAddress(
          formattedAddress: finalFormatted,
          locality: locality.isNotEmpty ? locality : city,
          city: city,
          state: state,
          pincode: pincode,
          latitude: latitude,
          longitude: longitude,
          isLowAccuracy: isLowAccuracy,
        );
      }
      if (resp.statusCode == 429 || resp.statusCode >= 500) {
        throw LocationFailure(
          LocationErrorType.unknown,
          'Geocoding HTTP ${resp.statusCode}',
        );
      }
    } on TimeoutException {
      throw const LocationFailure(LocationErrorType.timeout);
    } on SocketException {
      throw const LocationFailure(LocationErrorType.networkUnavailable);
    } on LocationFailure {
      rethrow;
    } catch (_) {}

    return ShopLocationAddress(
      formattedAddress:
          '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}',
      locality: '',
      city: '',
      state: '',
      pincode: '',
      latitude: latitude,
      longitude: longitude,
      isLowAccuracy: isLowAccuracy,
    );
  }

  /// Searches an address string and returns matching coordinates + label.
  Future<List<ShopLocationAddress>> searchAddress(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '5',
      });
      final resp = await _httpClient
          .get(
            uri,
            headers: {'User-Agent': 'VanthendaPaalkaran/1.0 (dairy-app)'},
          )
          .timeout(_networkTimeout);
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List<dynamic>;
        return list.whereType<Map>().map((raw) {
          final item = Map<String, dynamic>.from(raw);
          final lat = double.tryParse(item['lat']?.toString() ?? '') ?? 0.0;
          final lon = double.tryParse(item['lon']?.toString() ?? '') ?? 0.0;
          final addr = item['address'] as Map<String, dynamic>? ?? {};
          return ShopLocationAddress(
            formattedAddress: item['display_name']?.toString() ?? trimmed,
            locality:
                (addr['neighbourhood'] ??
                        addr['suburb'] ??
                        addr['quarter'] ??
                        addr['village'] ??
                        addr['hamlet'] ??
                        '')
                    .toString()
                    .trim(),
            city:
                (addr['city'] ?? addr['town'] ?? addr['state_district'] ?? '')
                    .toString()
                    .trim(),
            state: (addr['state'] ?? '').toString().trim(),
            pincode: (addr['postcode'] ?? '').toString().trim(),
            latitude: lat,
            longitude: lon,
          );
        }).toList();
      }
    } on TimeoutException {
      throw const LocationFailure(LocationErrorType.timeout);
    } on SocketException {
      throw const LocationFailure(LocationErrorType.networkUnavailable);
    } catch (_) {}

    // Fallback to platform geocoder
    try {
      final locs = await gc.Geocoding()
          .locationFromAddress(trimmed)
          .timeout(_networkTimeout);
      if (locs.isEmpty) return const [];
      final first = locs.first;
      final rev = await reverseGeocode(first.latitude, first.longitude);
      return [rev];
    } on TimeoutException {
      throw const LocationFailure(LocationErrorType.timeout);
    } on SocketException {
      throw const LocationFailure(LocationErrorType.networkUnavailable);
    } catch (_) {
      return const [];
    }
  }
}
