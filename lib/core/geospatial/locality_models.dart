/// Geographic place categories supported for dairy delivery localities.
class LocalityItem {
  const LocalityItem({
    required this.id,
    required this.name,
    required this.placeType,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    this.city = '',
    this.state = '',
    this.pincode = '',
    this.source = 'osm_overpass',
    this.isPrimary = false,
  });

  final String id;
  final String name;
  final String placeType;
  final double latitude;
  final double longitude;
  final double distanceMeters;
  final String city;
  final String state;
  final String pincode;
  final String source;
  final bool isPrimary;

  double get distanceKm => distanceMeters / 1000.0;

  LocalityItem copyWith({
    String? id,
    String? name,
    String? placeType,
    double? latitude,
    double? longitude,
    double? distanceMeters,
    String? city,
    String? state,
    String? pincode,
    String? source,
    bool? isPrimary,
  }) {
    return LocalityItem(
      id: id ?? this.id,
      name: name ?? this.name,
      placeType: placeType ?? this.placeType,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      source: source ?? this.source,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'place_type': placeType,
    'latitude': latitude,
    'longitude': longitude,
    'distance_meters': distanceMeters,
    'city': city,
    'state': state,
    'pincode': pincode,
    'source': source,
    'is_primary': isPrimary,
  };

  factory LocalityItem.fromMap(Map<String, dynamic> map) {
    return LocalityItem(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      placeType: map['place_type']?.toString() ?? 'neighbourhood',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      distanceMeters: (map['distance_meters'] as num?)?.toDouble() ?? 0.0,
      city: map['city']?.toString() ?? '',
      state: map['state']?.toString() ?? '',
      pincode: map['pincode']?.toString() ?? '',
      source: map['source']?.toString() ?? 'osm_overpass',
      isPrimary: map['is_primary'] as bool? ?? false,
    );
  }
}

/// Structured address returned from reverse geocoding a map pin.
class ShopLocationAddress {
  const ShopLocationAddress({
    required this.formattedAddress,
    required this.locality,
    required this.city,
    required this.state,
    required this.pincode,
    required this.latitude,
    required this.longitude,
    this.isLowAccuracy = false,
  });

  final String formattedAddress;
  final String locality;
  final String city;
  final String state;
  final String pincode;
  final double latitude;
  final double longitude;
  final bool isLowAccuracy;
}

/// Offline Hive cache model scoped per authenticated user & shop coordinates.
class VendorGeoCache {
  const VendorGeoCache({
    required this.userId,
    required this.shopLatitude,
    required this.shopLongitude,
    required this.shopAddress,
    required this.city,
    required this.pincode,
    required this.deliveryRadiusKm,
    required this.cachedLocalities,
    required this.selectedLocalityIds,
    required this.lastFetchedAt,
    required this.pendingSync,
  });

  final String userId;
  final double shopLatitude;
  final double shopLongitude;
  final String shopAddress;
  final String city;
  final String pincode;
  final int deliveryRadiusKm;
  final List<LocalityItem> cachedLocalities;
  final List<String> selectedLocalityIds;
  final DateTime? lastFetchedAt;
  final bool pendingSync;

  Map<String, dynamic> toMap() => {
    'user_id': userId,
    'shop_latitude': shopLatitude,
    'shop_longitude': shopLongitude,
    'shop_address': shopAddress,
    'city': city,
    'pincode': pincode,
    'delivery_radius_km': deliveryRadiusKm,
    'cached_localities': cachedLocalities.map((e) => e.toMap()).toList(),
    'selected_locality_ids': selectedLocalityIds,
    'last_fetched_at': lastFetchedAt?.toIso8601String(),
    'pending_sync': pendingSync,
  };

  factory VendorGeoCache.fromMap(Map<String, dynamic> map) {
    final rawLocalities = map['cached_localities'] as List<dynamic>? ?? const [];
    final rawSelected =
        map['selected_locality_ids'] as List<dynamic>? ?? const [];
    final fetchedRaw = map['last_fetched_at']?.toString();

    return VendorGeoCache(
      userId: map['user_id']?.toString() ?? '',
      shopLatitude: (map['shop_latitude'] as num?)?.toDouble() ?? 0.0,
      shopLongitude: (map['shop_longitude'] as num?)?.toDouble() ?? 0.0,
      shopAddress: map['shop_address']?.toString() ?? '',
      city: map['city']?.toString() ?? '',
      pincode: map['pincode']?.toString() ?? '',
      deliveryRadiusKm: (map['delivery_radius_km'] as num?)?.toInt() ?? 5,
      cachedLocalities: rawLocalities
          .whereType<Map>()
          .map((e) => LocalityItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      selectedLocalityIds: rawSelected.map((e) => e.toString()).toList(),
      lastFetchedAt: fetchedRaw != null ? DateTime.tryParse(fetchedRaw) : null,
      pendingSync: map['pending_sync'] as bool? ?? false,
    );
  }
}
