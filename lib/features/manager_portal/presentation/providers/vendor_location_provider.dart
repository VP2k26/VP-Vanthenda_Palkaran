import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/database/supabase_service.dart';
import '../../../../core/geospatial/geo_distance.dart';
import '../../../../core/geospatial/locality_discovery_provider.dart';
import '../../../../core/geospatial/locality_models.dart';
import '../../../../core/geospatial/location_service.dart';

/// Optional Supabase PostGIS provider for future migration to a maintained
/// `public.localities` dataset.
class SupabasePostGisLocalityProvider implements LocalityDataProvider {
  @override
  Future<List<LocalityItem>> fetchNearbyLocalities({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async {
    final rows = await SupabaseService.client.rpc(
      'get_nearby_localities',
      params: {
        'p_lat': latitude,
        'p_lng': longitude,
        'p_radius_meters': radiusMeters.clamp(500, 5000),
      },
    ) as List<dynamic>;

    return rows.whereType<Map>().map((raw) {
      final r = Map<String, dynamic>.from(raw);
      return LocalityItem(
        id: r['id']?.toString() ?? '',
        name: r['name']?.toString() ?? '',
        placeType: r['place_type']?.toString() ?? 'neighbourhood',
        latitude: (r['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (r['longitude'] as num?)?.toDouble() ?? 0.0,
        distanceMeters: (r['distance_meters'] as num?)?.toDouble() ?? 0.0,
        city: r['city']?.toString() ?? '',
        state: r['state']?.toString() ?? '',
        pincode: r['pincode']?.toString() ?? '',
        source: 'supabase_postgis',
      );
    }).toList();
  }

  @override
  Future<List<LocalityItem>> fetchNearbyStreets({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async =>
      const [];
}

class VendorLocationState {
  const VendorLocationState({
    this.shopLatitude,
    this.shopLongitude,
    this.shopAddress = '',
    this.primaryLocality = '',
    this.city = '',
    this.stateName = '',
    this.pincode = '',
    this.deliveryRadiusKm = 5,
    this.allLocalities5Km = const [],
    this.allStreets5Km = const [],
    this.includeStreets = false,
    this.isLoadingStreets = false,
    this.selectedLocalityIds = const [],
    this.isLoadingLocalities = false,
    this.isOfflineFallback = false,
    this.pendingSync = false,
    this.lastFetchedAt,
    this.errorType,
    this.addressEditedAfterPin = false,
  });

  final double? shopLatitude;
  final double? shopLongitude;
  final String shopAddress;
  final String primaryLocality;
  final String city;
  final String stateName;
  final String pincode;
  final int deliveryRadiusKm;
  final List<LocalityItem> allLocalities5Km;
  final List<LocalityItem> allStreets5Km;
  final bool includeStreets;
  final bool isLoadingStreets;
  final List<String> selectedLocalityIds;
  final bool isLoadingLocalities;
  final bool isOfflineFallback;
  final bool pendingSync;
  final DateTime? lastFetchedAt;
  final LocationErrorType? errorType;
  final bool addressEditedAfterPin;

  bool get hasConfirmedLocation =>
      shopLatitude != null && shopLongitude != null;

  /// Localities (and optional nearby streets) filtered locally in Dart by [deliveryRadiusKm].
  List<LocalityItem> get localitiesInRadius {
    final maxMeters = (deliveryRadiusKm * 1000.0) + 1.0;
    final locs = allLocalities5Km
        .where((l) => l.distanceMeters <= maxMeters)
        .toList();
    if (!includeStreets) return locs;
    final streets = allStreets5Km
        .where((s) => s.distanceMeters <= maxMeters)
        .toList();
    return [...locs, ...streets];
  }

  List<LocalityItem> get selectedLocalities {
    final idSet = selectedLocalityIds.toSet();
    final combined = [...allLocalities5Km, ...allStreets5Km];
    return combined.where((l) => idSet.contains(l.id)).toList();
  }

  /// Returns IDs of currently selected localities that would fall outside
  /// [newRadiusKm].
  List<String> outOfRadiusSelections(int newRadiusKm) {
    final maxMeters = (newRadiusKm * 1000.0) + 1.0;
    final byId = {
      for (final l in allLocalities5Km) l.id: l,
      for (final s in allStreets5Km) s.id: s,
    };
    return selectedLocalityIds.where((id) {
      final loc = byId[id];
      if (loc == null) return false;
      return loc.distanceMeters > maxMeters;
    }).toList();
  }

  VendorLocationState copyWith({
    double? shopLatitude,
    double? shopLongitude,
    String? shopAddress,
    String? primaryLocality,
    String? city,
    String? stateName,
    String? pincode,
    int? deliveryRadiusKm,
    List<LocalityItem>? allLocalities5Km,
    List<LocalityItem>? allStreets5Km,
    bool? includeStreets,
    bool? isLoadingStreets,
    List<String>? selectedLocalityIds,
    bool? isLoadingLocalities,
    bool? isOfflineFallback,
    bool? pendingSync,
    DateTime? lastFetchedAt,
    LocationErrorType? errorType,
    bool clearError = false,
    bool? addressEditedAfterPin,
  }) {
    return VendorLocationState(
      shopLatitude: shopLatitude ?? this.shopLatitude,
      shopLongitude: shopLongitude ?? this.shopLongitude,
      shopAddress: shopAddress ?? this.shopAddress,
      primaryLocality: primaryLocality ?? this.primaryLocality,
      city: city ?? this.city,
      stateName: stateName ?? this.stateName,
      pincode: pincode ?? this.pincode,
      deliveryRadiusKm: deliveryRadiusKm ?? this.deliveryRadiusKm,
      allLocalities5Km: allLocalities5Km ?? this.allLocalities5Km,
      allStreets5Km: allStreets5Km ?? this.allStreets5Km,
      includeStreets: includeStreets ?? this.includeStreets,
      isLoadingStreets: isLoadingStreets ?? this.isLoadingStreets,
      selectedLocalityIds: selectedLocalityIds ?? this.selectedLocalityIds,
      isLoadingLocalities: isLoadingLocalities ?? this.isLoadingLocalities,
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
      pendingSync: pendingSync ?? this.pendingSync,
      lastFetchedAt: lastFetchedAt ?? this.lastFetchedAt,
      errorType: clearError ? null : (errorType ?? this.errorType),
      addressEditedAfterPin:
          addressEditedAfterPin ?? this.addressEditedAfterPin,
    );
  }
}

class VendorGeoRepository {
  static String _hiveKey(String userId) => 'vendor_geo_cache_$userId';

  String? _currentUserId() {
    try {
      return SupabaseService.currentUserId;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCache(VendorGeoCache cache) async {
    if (cache.userId.isEmpty) return;
    try {
      if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
        await Hive.box(AppConfig.hiveSettingsBox).put(
          _hiveKey(cache.userId),
          cache.toMap(),
        );
      }
    } catch (e) {
      debugPrint('Hive geo cache save error: $e');
    }
  }

  VendorGeoCache? loadCache({String? overrideUserId}) {
    final userId = overrideUserId ?? _currentUserId();
    if (userId == null || userId.isEmpty) return null;
    try {
      if (!Hive.isBoxOpen(AppConfig.hiveSettingsBox)) return null;
      final raw = Hive.box(AppConfig.hiveSettingsBox).get(_hiveKey(userId));
      if (raw is Map) {
        final cache = VendorGeoCache.fromMap(Map<String, dynamic>.from(raw));
        // Enforce strict account isolation
        if (cache.userId != userId) return null;
        return cache;
      }
    } catch (e) {
      debugPrint('Hive geo cache load error: $e');
    }
    return null;
  }

  /// Syncs selected localities & vendor delivery areas to Supabase without
  /// creating duplicate rows.
  Future<bool> syncDeliveryAreas({
    required String vendorId,
    required List<LocalityItem> selectedLocalities,
    required String primaryLocalityName,
  }) async {
    try {
      if (selectedLocalities.isNotEmpty) {
        final localityRows = selectedLocalities.map((l) => {
              'id': l.id,
              'name': l.name,
              'place_type': l.placeType,
              'city': l.city,
              'state': l.state,
              'pincode': l.pincode,
              'latitude': l.latitude,
              'longitude': l.longitude,
              'source': l.source,
            }).toList();

        await SupabaseService.client
            .from('localities')
            .upsert(localityRows, onConflict: 'id');
      }

      // Replace vendor_delivery_areas cleanly for this vendor
      await SupabaseService.client
          .from('vendor_delivery_areas')
          .delete()
          .eq('vendor_id', vendorId);

      if (selectedLocalities.isNotEmpty) {
        final areaRows = selectedLocalities.map((l) => {
              'vendor_id': vendorId,
              'locality_id': l.id,
              'locality_name': l.name,
              'distance_km': double.parse(l.distanceKm.toStringAsFixed(3)),
              'is_primary': primaryLocalityName.isNotEmpty &&
                  l.name.toLowerCase() == primaryLocalityName.toLowerCase(),
            }).toList();

        await SupabaseService.client
            .from('vendor_delivery_areas')
            .upsert(areaRows, onConflict: 'vendor_id,locality_id');
      }
      if (kDebugMode) {
        debugPrint('[SUPABASE] Address synchronized');
      }
      return true;
    } catch (e) {
      debugPrint('Supabase delivery area sync error: $e');
      return false;
    }
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

final localityDataProvider = Provider<LocalityDataProvider>(
  (ref) => OverpassLocalityProvider(),
);

final vendorGeoRepositoryProvider = Provider<VendorGeoRepository>(
  (ref) => VendorGeoRepository(),
);

class VendorLocationNotifier extends Notifier<VendorLocationState> {
  int _confirmSeq = 0;

  @override
  VendorLocationState build() {
    return const VendorLocationState();
  }

  Future<void> retryDiscovery({String? userId}) async {
    if (!state.hasConfirmedLocation) return;
    await confirmShopLocation(
      ShopLocationAddress(
        formattedAddress: state.shopAddress,
        locality: state.primaryLocality,
        city: state.city,
        state: state.stateName,
        pincode: state.pincode,
        latitude: state.shopLatitude!,
        longitude: state.shopLongitude!,
      ),
      forceRefresh: true,
      userId: userId,
    );
  }

  /// Hydrates location state from an already-loaded Supabase BusinessProfileState
  /// when local Hive geo cache is not yet populated (e.g. fresh device login).
  void hydrateFromProfileIfNeeded({
    double? latitude,
    double? longitude,
    String address = '',
    String city = '',
    String pincode = '',
    int deliveryRadiusKm = 5,
  }) {
    if (state.hasConfirmedLocation) return;
    if (latitude == null || longitude == null) return;
    state = state.copyWith(
      shopLatitude: latitude,
      shopLongitude: longitude,
      shopAddress: address,
      city: city,
      pincode: pincode,
      deliveryRadiusKm: deliveryRadiusKm.clamp(1, 5),
      addressEditedAfterPin: false,
    );
    if (kDebugMode) {
      debugPrint('[PROVIDER] Hydrated location state from saved profile');
    }
  }

  String _effectiveUserId([String? explicit]) {
    if (explicit != null && explicit.isNotEmpty) return explicit;
    try {
      return SupabaseService.currentUserId ?? 'local_guest';
    } catch (_) {
      return 'local_guest';
    }
  }

  Future<void> loadFromCache({String? userId}) async {
    final uid = _effectiveUserId(userId);
    final cache = ref.read(vendorGeoRepositoryProvider).loadCache(
          overrideUserId: uid,
        );
    if (cache == null) return;

    state = VendorLocationState(
      shopLatitude: cache.shopLatitude,
      shopLongitude: cache.shopLongitude,
      shopAddress: cache.shopAddress,
      city: cache.city,
      pincode: cache.pincode,
      deliveryRadiusKm: cache.deliveryRadiusKm.clamp(1, 5),
      allLocalities5Km: cache.cachedLocalities,
      selectedLocalityIds: cache.selectedLocalityIds,
      lastFetchedAt: cache.lastFetchedAt,
      pendingSync: cache.pendingSync,
    );
  }

  /// Sets confirmed shop location, checks cache for same coordinates, or
  /// fetches 5 km localities once and caches them in Hive.
  Future<void> confirmShopLocation(
    ShopLocationAddress address, {
    bool forceRefresh = false,
    String? userId,
  }) async {
    final seq = ++_confirmSeq;
    final uid = _effectiveUserId(userId);
    final prevLat = state.shopLatitude;
    final prevLng = state.shopLongitude;
    final movedShop = prevLat == null ||
        prevLng == null ||
        GeoDistance.distanceMeters(
              prevLat,
              prevLng,
              address.latitude,
              address.longitude,
            ) >=
            50.0;

    // If shop moved, clear stale localities & selections from previous location
    state = state.copyWith(
      shopLatitude: address.latitude,
      shopLongitude: address.longitude,
      shopAddress: address.formattedAddress,
      primaryLocality: address.locality,
      city: address.city,
      stateName: address.state,
      pincode: address.pincode,
      allLocalities5Km: movedShop ? const [] : state.allLocalities5Km,
      allStreets5Km: movedShop ? const [] : state.allStreets5Km,
      selectedLocalityIds: movedShop ? const [] : state.selectedLocalityIds,
      isLoadingLocalities: true,
      isOfflineFallback: false,
      pendingSync: true,
      clearError: true,
      addressEditedAfterPin: false,
    );
    if (kDebugMode) {
      debugPrint('[PROVIDER] Address state updated (seq=$seq)');
    }

    // Check Hive cache for matching coordinates (within 50m) if not forcing refresh
    if (!forceRefresh) {
      final cached = ref.read(vendorGeoRepositoryProvider).loadCache(
            overrideUserId: uid,
          );
      if (cached != null &&
          cached.cachedLocalities.isNotEmpty &&
          GeoDistance.distanceMeters(
                cached.shopLatitude,
                cached.shopLongitude,
                address.latitude,
                address.longitude,
              ) <
              50.0) {
        final age = cached.lastFetchedAt == null
            ? const Duration(days: 99)
            : DateTime.now().difference(cached.lastFetchedAt!);
        if (age < const Duration(hours: 24)) {
          state = state.copyWith(
            allLocalities5Km: cached.cachedLocalities,
            selectedLocalityIds: movedShop
                ? _defaultSuggestedIds(cached.cachedLocalities, address.locality)
                : state.selectedLocalityIds,
            isLoadingLocalities: false,
            lastFetchedAt: cached.lastFetchedAt,
          );
          await _persistCache(uid);
          return;
        }
      }
    }

    // Fetch 5 km coverage from configured LocalityDataProvider (Overpass API)
    try {
      final fetched = await ref
          .read(localityDataProvider)
          .fetchNearbyLocalities(
            latitude: address.latitude,
            longitude: address.longitude,
            radiusMeters: 5000,
          );
      if (seq != _confirmSeq) return;
      final merged = _withPrimaryFallback(fetched, address);
      final now = DateTime.now();
      state = state.copyWith(
        allLocalities5Km: merged,
        selectedLocalityIds: _defaultSuggestedIds(merged, address.locality),
        isLoadingLocalities: false,
        isOfflineFallback: false,
        lastFetchedAt: now,
        clearError: true,
      );
      await _persistCache(uid);
    } on LocationFailure catch (e) {
      // Offline / timeout fallback: reuse cache ONLY if same shop coordinates
      final cached = ref.read(vendorGeoRepositoryProvider).loadCache(
            overrideUserId: uid,
          );
      final canUseCache = cached != null &&
          cached.cachedLocalities.isNotEmpty &&
          GeoDistance.distanceMeters(
                cached.shopLatitude,
                cached.shopLongitude,
                address.latitude,
                address.longitude,
              ) <
              50.0;
      if (seq != _confirmSeq) return;
      final fallbackList = canUseCache
          ? cached.cachedLocalities
          : _withPrimaryFallback(const [], address);
      state = state.copyWith(
        allLocalities5Km: fallbackList,
        selectedLocalityIds: fallbackList.isNotEmpty
            ? _defaultSuggestedIds(fallbackList, address.locality)
            : state.selectedLocalityIds,
        isLoadingLocalities: false,
        isOfflineFallback: canUseCache,
        errorType: e.type,
      );
      await _persistCache(uid);
    } catch (_) {
      if (seq != _confirmSeq) return;
      state = state.copyWith(
        isLoadingLocalities: false,
        errorType: LocationErrorType.unknown,
      );
    }
  }

  List<LocalityItem> _withPrimaryFallback(
    List<LocalityItem> fetched,
    ShopLocationAddress address,
  ) {
    final primary = address.locality.trim();
    if (primary.isEmpty) return fetched;
    final alreadyHas = fetched.any(
      (l) => l.name.toLowerCase() == primary.toLowerCase(),
    );
    if (alreadyHas) return fetched;
    final primaryItem = LocalityItem(
      id: 'primary:${address.latitude.toStringAsFixed(4)}_${address.longitude.toStringAsFixed(4)}',
      name: primary,
      placeType: 'locality',
      latitude: address.latitude,
      longitude: address.longitude,
      distanceMeters: 0.0,
      city: address.city,
      state: address.state,
      pincode: address.pincode,
      source: 'reverse_geocode',
      isPrimary: true,
    );
    return [primaryItem, ...fetched];
  }

  /// Suggests only the dairy's own primary locality when found (never auto-selects all).
  List<String> _defaultSuggestedIds(
    List<LocalityItem> localities,
    String primaryName,
  ) {
    if (primaryName.trim().isEmpty) return const [];
    final target = primaryName.trim().toLowerCase();
    for (final l in localities) {
      if (l.name.toLowerCase() == target) {
        return [l.id];
      }
    }
    return const [];
  }

  /// Toggles optional street-level discovery near the confirmed shop address.
  Future<void> toggleIncludeStreets(bool value) async {
    state = state.copyWith(includeStreets: value);
    if (!value || !state.hasConfirmedLocation) return;
    if (state.allStreets5Km.isNotEmpty || state.isLoadingStreets) return;

    state = state.copyWith(isLoadingStreets: true);
    try {
      final streets = await ref
          .read(localityDataProvider)
          .fetchNearbyStreets(
            latitude: state.shopLatitude!,
            longitude: state.shopLongitude!,
            radiusMeters: 5000,
          );
      state = state.copyWith(
        allStreets5Km: streets,
        isLoadingStreets: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingStreets: false);
    }
  }

  /// Updates delivery radius (1..5 km) locally in Dart without API requests.
  /// If [removeOutOfRadius] is true, removes selections outside [newRadiusKm].
  Future<void> setDeliveryRadius(
    int newRadiusKm, {
    bool removeOutOfRadius = true,
    String? userId,
  }) async {
    final clamped = newRadiusKm.clamp(1, 5);
    var updatedIds = List<String>.from(state.selectedLocalityIds);
    if (removeOutOfRadius) {
      final toRemove = state.outOfRadiusSelections(clamped).toSet();
      updatedIds.removeWhere(toRemove.contains);
    }
    state = state.copyWith(
      deliveryRadiusKm: clamped,
      selectedLocalityIds: updatedIds,
      pendingSync: true,
    );
    await _persistCache(_effectiveUserId(userId));
  }

  Future<void> toggleLocality(String localityId, {String? userId}) async {
    final updated = List<String>.from(state.selectedLocalityIds);
    if (updated.contains(localityId)) {
      updated.remove(localityId);
    } else {
      updated.add(localityId);
    }
    state = state.copyWith(
      selectedLocalityIds: updated,
      pendingSync: true,
    );
    await _persistCache(_effectiveUserId(userId));
  }

  Future<void> setSelectedLocalities(
    List<String> ids, {
    String? userId,
  }) async {
    state = state.copyWith(
      selectedLocalityIds: ids.toSet().toList(),
      pendingSync: true,
    );
    await _persistCache(_effectiveUserId(userId));
  }

  /// Manual locality pin fallback when a locality is missing from Overpass.
  Future<bool> addManualLocality({
    required String name,
    required double latitude,
    required double longitude,
    String? userId,
  }) async {
    if (!state.hasConfirmedLocation) return false;
    final dist = GeoDistance.distanceMeters(
      state.shopLatitude!,
      state.shopLongitude!,
      latitude,
      longitude,
    );
    if (dist > GeoDistance.maxDeliveryRadiusMeters + 1.0) {
      return false;
    }

    final id =
        'manual:${latitude.toStringAsFixed(5)}_${longitude.toStringAsFixed(5)}';
    final item = LocalityItem(
      id: id,
      name: name.trim(),
      placeType: 'manual',
      latitude: latitude,
      longitude: longitude,
      distanceMeters: dist,
      city: state.city,
      state: state.stateName,
      pincode: state.pincode,
      source: 'manual_pin',
    );

    final updatedList = [
      ...state.allLocalities5Km.where((l) => l.id != id),
      item,
    ]..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

    final updatedIds = {
      ...state.selectedLocalityIds,
      id,
    }.toList();

    state = state.copyWith(
      allLocalities5Km: updatedList,
      selectedLocalityIds: updatedIds,
      pendingSync: true,
    );
    await _persistCache(_effectiveUserId(userId));
    return true;
  }

  void markAddressEditedManually(String newAddress) {
    state = state.copyWith(
      shopAddress: newAddress,
      addressEditedAfterPin: state.hasConfirmedLocation,
      pendingSync: true,
    );
  }

  Future<void> markSynced({String? userId}) async {
    state = state.copyWith(pendingSync: false);
    await _persistCache(_effectiveUserId(userId));
  }

  Future<void> _persistCache(String uid) async {
    if (!state.hasConfirmedLocation) return;
    await ref.read(vendorGeoRepositoryProvider).saveCache(
          VendorGeoCache(
            userId: uid,
            shopLatitude: state.shopLatitude!,
            shopLongitude: state.shopLongitude!,
            shopAddress: state.shopAddress,
            city: state.city,
            pincode: state.pincode,
            deliveryRadiusKm: state.deliveryRadiusKm,
            cachedLocalities: state.allLocalities5Km,
            selectedLocalityIds: state.selectedLocalityIds,
            lastFetchedAt: state.lastFetchedAt,
            pendingSync: state.pendingSync,
          ),
        );
    if (kDebugMode) {
      debugPrint('[HIVE] Address saved');
    }
  }
}

final vendorLocationProvider =
    NotifierProvider<VendorLocationNotifier, VendorLocationState>(
      VendorLocationNotifier.new,
    );
