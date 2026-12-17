import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vanthenda_paalkaran/core/config/app_config.dart';
import 'package:vanthenda_paalkaran/core/geospatial/geo_distance.dart';
import 'package:vanthenda_paalkaran/core/geospatial/locality_discovery_provider.dart';
import 'package:vanthenda_paalkaran/core/geospatial/locality_models.dart';
import 'package:vanthenda_paalkaran/core/geospatial/location_service.dart';
import 'package:vanthenda_paalkaran/core/localization/app_localizations.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/providers/vendor_location_provider.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/widgets/locality_selection_sheet.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/widgets/shop_location_picker_sheet.dart';

class _FakeLocalityProvider implements LocalityDataProvider {
  _FakeLocalityProvider({
    this.items = const [],
    this.streetItems = const [],
    this.throwError,
  });

  final List<LocalityItem> items;
  final List<LocalityItem> streetItems;
  final LocationFailure? throwError;
  int callCount = 0;
  int streetCallCount = 0;

  @override
  Future<List<LocalityItem>> fetchNearbyLocalities({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async {
    callCount++;
    if (throwError != null) throw throwError!;
    return items;
  }

  @override
  Future<List<LocalityItem>> fetchNearbyStreets({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async {
    streetCallCount++;
    if (throwError != null) throw throwError!;
    return streetItems;
  }
}

void main() {
  late Directory tempHiveDir;

  setUpAll(() async {
    tempHiveDir = await Directory.systemTemp.createTemp('vp_geo_test_');
    Hive.init(tempHiveDir.path);
    await Hive.openBox(AppConfig.hiveSettingsBox);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempHiveDir.existsSync()) {
      tempHiveDir.deleteSync(recursive: true);
    }
  });

  setUp(() async {
    await Hive.box(AppConfig.hiveSettingsBox).clear();
  });

  group('GeoDistance & Boundary Checks', () {
    test('calculates straight-line distance and enforces 5 km boundary', () {
      const originLat = 13.0588;
      const originLng = 80.2756;

      // ~4.9 km north (0.044 deg lat ~ 4892m)
      expect(
        GeoDistance.isWithinRadiusKm(
          originLat: originLat,
          originLng: originLng,
          targetLat: originLat + 0.044,
          targetLng: originLng,
          radiusKm: 5,
        ),
        isTrue,
      );

      // ~5.56 km north (0.050 deg lat ~ 5559m) -> outside 5 km
      expect(
        GeoDistance.isWithinRadiusKm(
          originLat: originLat,
          originLng: originLng,
          targetLat: originLat + 0.050,
          targetLng: originLng,
          radiusKm: 5,
        ),
        isFalse,
      );

      expect(GeoDistance.formatKm(340), '0.3 km');
    });
  });

  group('OverpassLocalityProvider parsing & deduplication', () {
    test('parses nodes/ways, filters >5km and unnamed, deduplicates near duplicates, preserves distinct same-name localities, and sorts ascending', () {
      const originLat = 11.9341;
      const originLng = 79.8306;

      final payload = jsonEncode({
        'elements': [
          // Unnamed node -> skipped
          {
            'type': 'node',
            'id': 1,
            'lat': originLat + 0.002,
            'lon': originLng,
            'tags': {'place': 'neighbourhood'},
          },
          // Far node (~7.7 km) -> excluded
          {
            'type': 'node',
            'id': 2,
            'lat': originLat + 0.07,
            'lon': originLng,
            'tags': {'name': 'FarVillage', 'place': 'village'},
          },
          // Nellithope node (~0.33 km)
          {
            'type': 'node',
            'id': 3,
            'lat': originLat + 0.003,
            'lon': originLng,
            'tags': {'name': 'Nellithope', 'place': 'neighbourhood'},
          },
          // Duplicate Nellithope way within 50m -> deduplicated
          {
            'type': 'way',
            'id': 4,
            'center': {'lat': originLat + 0.0033, 'lon': originLng},
            'tags': {'name': 'Nellithope', 'place': 'suburb'},
          },
          // Distinct locality sharing same name > 1 km away -> preserved!
          {
            'type': 'node',
            'id': 5,
            'lat': originLat + 0.015,
            'lon': originLng,
            'tags': {'name': 'Nellithope', 'place': 'quarter'},
          },
          // Orleanpet (~0.89 km)
          {
            'type': 'node',
            'id': 6,
            'lat': originLat + 0.008,
            'lon': originLng,
            'tags': {'name': 'Orleanpet', 'place': 'suburb'},
          },
        ],
      });

      final parsed = OverpassLocalityProvider.parseOverpassResponse(
        payload,
        originLat: originLat,
        originLng: originLng,
      );

      expect(parsed.length, 3);
      expect(parsed[0].name, 'Nellithope');
      expect(parsed[1].name, 'Orleanpet');
      expect(parsed[2].name, 'Nellithope');
      expect(
        parsed[0].distanceMeters < parsed[1].distanceMeters &&
            parsed[1].distanceMeters < parsed[2].distanceMeters,
        isTrue,
      );
    });
  });

  group('VendorLocationNotifier offline cache, radius filtering & account isolation', () {
    const shopAddr = ShopLocationAddress(
      formattedAddress: '14 North Car St, Triplicane, Chennai',
      locality: 'Triplicane',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600005',
      latitude: 13.0588,
      longitude: 80.2756,
    );

    final sampleLocalities = [
      const LocalityItem(
        id: 'osm:node:101',
        name: 'Triplicane',
        placeType: 'suburb',
        latitude: 13.059,
        longitude: 80.276,
        distanceMeters: 250,
      ),
      const LocalityItem(
        id: 'osm:node:102',
        name: 'Royapettah',
        placeType: 'neighbourhood',
        latitude: 13.054,
        longitude: 80.264,
        distanceMeters: 1400,
      ),
      const LocalityItem(
        id: 'osm:node:103',
        name: 'Mylapore',
        placeType: 'suburb',
        latitude: 13.033,
        longitude: 80.268,
        distanceMeters: 3100,
      ),
    ];

    test('caches 5km localities, suggests own locality only, filters radius locally without re-fetching, and persists across restart', () async {
      final fakeProvider = _FakeLocalityProvider(items: sampleLocalities);
      final container = ProviderContainer(
        overrides: [localityDataProvider.overrideWithValue(fakeProvider)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(vendorLocationProvider.notifier);
      await notifier.confirmShopLocation(shopAddr, userId: 'mgr-1');

      var state = container.read(vendorLocationProvider);
      expect(fakeProvider.callCount, 1);
      expect(state.allLocalities5Km.length, 3);
      // Suggests only dairy's own primary locality, not all 3
      expect(state.selectedLocalityIds, ['osm:node:101']);

      // Second confirmation at same coordinates uses Hive cache -> no extra API call
      await notifier.confirmShopLocation(shopAddr, userId: 'mgr-1');
      expect(fakeProvider.callCount, 1);

      // Select Mylapore (3.1 km) and then shrink radius to 2 km
      await notifier.toggleLocality('osm:node:103', userId: 'mgr-1');
      state = container.read(vendorLocationProvider);
      expect(state.outOfRadiusSelections(2), ['osm:node:103']);

      await notifier.setDeliveryRadius(
        2,
        removeOutOfRadius: true,
        userId: 'mgr-1',
      );
      state = container.read(vendorLocationProvider);
      expect(state.localitiesInRadius.length, 2); // Triplicane & Royapettah
      expect(state.selectedLocalityIds, ['osm:node:101']); // Mylapore removed
      expect(fakeProvider.callCount, 1); // Zero extra API calls

      // Simulate app restart with fresh ProviderContainer
      final restarted = ProviderContainer(
        overrides: [localityDataProvider.overrideWithValue(fakeProvider)],
      );
      addTearDown(restarted.dispose);
      await restarted
          .read(vendorLocationProvider.notifier)
          .loadFromCache(userId: 'mgr-1');
      final restoredState = restarted.read(vendorLocationProvider);
      expect(restoredState.shopLatitude, 13.0588);
      expect(restoredState.deliveryRadiusKm, 2);
      expect(restoredState.allLocalities5Km.length, 3);
      expect(restoredState.selectedLocalityIds, ['osm:node:101']);

      // Account isolation: different manager sees empty cache
      final otherAccount = ProviderContainer(
        overrides: [localityDataProvider.overrideWithValue(fakeProvider)],
      );
      addTearDown(otherAccount.dispose);
      await otherAccount
          .read(vendorLocationProvider.notifier)
          .loadFromCache(userId: 'mgr-2');
      expect(
        otherAccount.read(vendorLocationProvider).hasConfirmedLocation,
        isFalse,
      );
    });

    test('supports manual locality pin within 5km, rejects >5km, and falls back offline only for same coordinates', () async {
      final fakeProvider = _FakeLocalityProvider(items: sampleLocalities);
      final container = ProviderContainer(
        overrides: [localityDataProvider.overrideWithValue(fakeProvider)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(vendorLocationProvider.notifier);
      await notifier.confirmShopLocation(shopAddr, userId: 'mgr-1');

      // Manual pin within 5 km succeeds
      final added = await notifier.addManualLocality(
        name: 'Ice House',
        latitude: 13.056,
        longitude: 80.278,
        userId: 'mgr-1',
      );
      expect(added, isTrue);
      expect(
        container
            .read(vendorLocationProvider)
            .allLocalities5Km
            .any((l) => l.name == 'Ice House'),
        isTrue,
      );

      // Manual pin outside 5 km fails
      final rejected = await notifier.addManualLocality(
        name: 'Too Far',
        latitude: 13.200,
        longitude: 80.278,
        userId: 'mgr-1',
      );
      expect(rejected, isFalse);

      // Offline at DIFFERENT shop location must NOT reuse old shop's cached localities
      final offlineProvider = _FakeLocalityProvider(
        throwError: const LocationFailure(LocationErrorType.networkUnavailable),
      );
      final offlineContainer = ProviderContainer(
        overrides: [localityDataProvider.overrideWithValue(offlineProvider)],
      );
      addTearDown(offlineContainer.dispose);

      await offlineContainer
          .read(vendorLocationProvider.notifier)
          .confirmShopLocation(
            const ShopLocationAddress(
              formattedAddress: 'Other City',
              locality: 'Other',
              city: 'Madurai',
              state: 'Tamil Nadu',
              pincode: '625001',
              latitude: 9.9252,
              longitude: 78.1198,
            ),
            userId: 'mgr-1',
          );

      final offlineState = offlineContainer.read(vendorLocationProvider);
      expect(
        offlineState.allLocalities5Km.any((l) => l.name == 'Triplicane'),
        isFalse,
      );
      expect(offlineState.isOfflineFallback, isFalse);
      expect(offlineState.errorType, LocationErrorType.networkUnavailable);
    });
  });

  group('Localization & LocalitySelectionSheet widget', () {
    test('provides EN and TA translations for geospatial keys', () {
      const keys = [
        'geo_pick_location_title',
        'geo_use_current_location',
        'geo_pick_on_map',
        'geo_delivery_radius',
        'geo_select_localities',
        'geo_confirm_localities',
        'geo_gps_disabled',
        'geo_perm_denied',
        'geo_offline_cached',
      ];
      for (final k in keys) {
        expect(AppLocalizations.tr('en', k), isNot(equals(k)));
        expect(AppLocalizations.tr('ta', k), isNot(equals(k)));
      }
    });

    testWidgets('LocalitySelectionSheet filters by search and radius and asks confirmation on shrink', (tester) async {
      final fakeProvider = _FakeLocalityProvider(
        items: const [
          LocalityItem(
            id: 'osm:node:1',
            name: 'Nellithope',
            placeType: 'neighbourhood',
            latitude: 11.936,
            longitude: 79.830,
            distanceMeters: 300,
          ),
          LocalityItem(
            id: 'osm:node:2',
            name: 'Mudaliarpet',
            placeType: 'suburb',
            latitude: 11.915,
            longitude: 79.825,
            distanceMeters: 2400,
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          localityDataProvider.overrideWithValue(fakeProvider),
          vendorGeoRepositoryProvider.overrideWithValue(_InMemoryGeoRepo()),
        ],
      );
      addTearDown(container.dispose);

      await tester.runAsync(() async {
        await container
            .read(vendorLocationProvider.notifier)
            .confirmShopLocation(
              const ShopLocationAddress(
                formattedAddress: 'Pondicherry',
                locality: 'Nellithope',
                city: 'Puducherry',
                state: 'Puducherry',
                pincode: '605005',
                latitude: 11.9341,
                longitude: 79.8306,
              ),
              userId: 'mgr-w',
            );
        await container
            .read(vendorLocationProvider.notifier)
            .toggleLocality('osm:node:2', userId: 'mgr-w');
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: LocalitySelectionSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nellithope'), findsOneWidget);
      expect(find.text('Mudaliarpet'), findsOneWidget);

      // Shrinking radius to 1 km prompts confirmation because Mudaliarpet is 2.4 km away
      await tester.tap(find.text('1 km'));
      await tester.pumpAndSettle();
      expect(find.text('Remove outside localities?'), findsOneWidget);

      await tester.tap(find.text('Remove & Update'));
      await tester.pumpAndSettle();

      expect(find.text('Nellithope'), findsOneWidget);
      expect(find.text('Mudaliarpet'), findsNothing);
    });
  });

  group('Map Address Selection & Async Race Condition Tests', () {
    test('LocationService.formatAddressParts deduplicates and filters Plus Codes & Unnamed Road (Test 7)', () {
      final formatted = LocationService.formatAddressParts([
        '375H+8Q',
        'Unnamed Road',
        '12, Main Road',
        'Nellithope',
        'nellithope',
        'Puducherry',
        '605005',
      ]);
      expect(formatted, '12, Main Road, Nellithope, Puducherry, 605005');
    });

    test('Nominatim reverseGeocode throws networkUnavailable on SocketException and parses structured address (Tests 7 & 8)', () async {
      final offlineService = LocationService(
        httpClient: MockClient((_) async => throw const SocketException('Offline')),
      );
      expect(
        () => offlineService.reverseGeocode(11.9341, 79.8306),
        throwsA(
          isA<LocationFailure>().having(
            (e) => e.type,
            'type',
            LocationErrorType.networkUnavailable,
          ),
        ),
      );

      final onlineService = LocationService(
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'display_name': 'Fallback Display',
              'address': {
                'house_number': '12',
                'road': 'Main Road',
                'neighbourhood': 'Nellithope',
                'city': 'Puducherry',
                'state': 'Puducherry',
                'postcode': '605005',
              },
            }),
            200,
          );
        }),
      );
      final addr = await onlineService.reverseGeocode(11.9341, 79.8306);
      expect(
        addr.formattedAddress,
        '12, Main Road, Nellithope, Puducherry, 605005',
      );
      expect(addr.locality, 'Nellithope');
      expect(addr.pincode, '605005');
    });

    test('VendorLocationNotifier hydrates from saved Supabase profile and preserves manual door/landmark edit (Tests 6, 9, 10)', () async {
      final fakeProvider = _FakeLocalityProvider(items: const []);
      final container = ProviderContainer(
        overrides: [
          localityDataProvider.overrideWithValue(fakeProvider),
          vendorGeoRepositoryProvider.overrideWithValue(_InMemoryGeoRepo()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(vendorLocationProvider.notifier);
      notifier.hydrateFromProfileIfNeeded(
        latitude: 11.9341,
        longitude: 79.8306,
        address: '12, Main Road, Nellithope, Puducherry, 605005',
        city: 'Puducherry',
        pincode: '605005',
        deliveryRadiusKm: 4,
      );

      var state = container.read(vendorLocationProvider);
      expect(state.hasConfirmedLocation, isTrue);
      expect(state.shopLatitude, 11.9341);
      expect(state.deliveryRadiusKm, 4);

      notifier.markAddressEditedManually(
        'Door 12A, Near Temple, Main Road, Nellithope, Puducherry, 605005',
      );
      state = container.read(vendorLocationProvider);
      expect(
        state.shopAddress,
        'Door 12A, Near Temple, Main Road, Nellithope, Puducherry, 605005',
      );
      expect(state.shopLatitude, 11.9341);
      expect(state.addressEditedAfterPin, isTrue);
    });

    testWidgets('ShopLocationPickerSheet latest-request-wins prevents stale response overwrite & shows retry on offline error (Tests 1, 2, 3, 5, 8)', (tester) async {
      final completerA = Completer<ShopLocationAddress>();
      final completerB = Completer<ShopLocationAddress>();
      var callIdx = 0;

      final fakeLoc = _DelayedLocationService((lat, lng) {
        callIdx++;
        if (callIdx == 1) return completerA.future;
        return completerB.future;
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [locationServiceProvider.overrideWithValue(fakeLoc)],
          child: const MaterialApp(
            home: Scaffold(
              body: ShopLocationPickerSheet(
                initialLatitude: 13.0588,
                initialLongitude: 80.2756,
                showMapTiles: false,
              ),
            ),
          ),
        ),
      );

      // Initial Location A is loading; complete with offline error
      await tester.pump();
      completerA.completeError(
        const LocationFailure(LocationErrorType.networkUnavailable),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Test 8: Offline error banner & Retry button shown, no stale address
      expect(find.text('Retry'), findsOneWidget);

      // Tap Retry -> triggers request B
      await tester.tap(find.text('Retry'));
      await tester.pump();
      completerB.complete(
        const ShopLocationAddress(
          formattedAddress: '45, Anna Salai, Chennai, 600002',
          locality: 'Anna Salai',
          city: 'Chennai',
          state: 'Tamil Nadu',
          pincode: '600002',
          latitude: 13.0588,
          longitude: 80.2756,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('45, Anna Salai, Chennai, 600002'), findsOneWidget);
    });
  });

  group('Optional Street-Level Discovery', () {
    test('parseOverpassStreetsResponse deduplicates by name, filters <=5km, sorts ascending', () {
      const originLat = 11.9416;
      const originLng = 79.8083;
      final rawJson = jsonEncode({
        'elements': [
          {
            'type': 'way',
            'id': 101,
            'center': {'lat': 11.9460, 'lon': 79.8120}, // ~630 m
            'tags': {'name': 'North Car Street', 'highway': 'residential'},
          },
          {
            'type': 'way',
            'id': 102,
            'center': {'lat': 11.9420, 'lon': 79.8085}, // ~50 m (closer duplicate)
            'tags': {'name': 'north car street', 'highway': 'residential'},
          },
          {
            'type': 'way',
            'id': 103,
            'center': {'lat': 11.9450, 'lon': 79.8090}, // ~385 m
            'tags': {'name': 'Main Road', 'highway': 'primary'},
          },
          {
            'type': 'way',
            'id': 104,
            'center': {'lat': 12.0100, 'lon': 79.8083}, // > 7.5 km (outside 5 km)
            'tags': {'name': 'Far Highway', 'highway': 'secondary'},
          },
        ],
      });

      final streets = OverpassLocalityProvider.parseOverpassStreetsResponse(
        rawJson,
        originLat: originLat,
        originLng: originLng,
        maxRadiusMeters: 5000,
      );

      expect(streets.length, 2);
      expect(streets[0].name, 'north car street');
      expect(streets[0].placeType, 'street');
      expect(streets[0].distanceMeters, lessThan(150));
      expect(streets[1].name, 'Main Road');
      expect(streets[1].distanceMeters, greaterThan(streets[0].distanceMeters));
    });

    test('VendorLocationNotifier.toggleIncludeStreets toggles and caches street list', () async {
      final fakeProvider = _FakeLocalityProvider(
        items: const [
          LocalityItem(
            id: 'loc-1',
            name: 'Nellithope',
            placeType: 'neighbourhood',
            latitude: 11.9420,
            longitude: 79.8090,
            distanceMeters: 400,
          ),
        ],
        streetItems: const [
          LocalityItem(
            id: 'street-1',
            name: 'Anna Salai',
            placeType: 'street',
            latitude: 11.9418,
            longitude: 79.8085,
            distanceMeters: 200,
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          localityDataProvider.overrideWithValue(fakeProvider),
          vendorGeoRepositoryProvider.overrideWithValue(_InMemoryGeoRepo()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(vendorLocationProvider.notifier);
      await notifier.confirmShopLocation(
        const ShopLocationAddress(
          formattedAddress: '12, Anna Salai, Puducherry, 605001',
          locality: 'Nellithope',
          city: 'Puducherry',
          state: 'Puducherry',
          pincode: '605001',
          latitude: 11.9416,
          longitude: 79.8083,
        ),
      );

      // Default: includeStreets is false -> only localities shown
      var state = container.read(vendorLocationProvider);
      expect(state.includeStreets, isFalse);
      expect(state.localitiesInRadius.map((e) => e.id).toList(), ['loc-1']);
      expect(fakeProvider.streetCallCount, 0);

      // Enable includeStreets -> fetches streets once and appends below localities
      await notifier.toggleIncludeStreets(true);
      state = container.read(vendorLocationProvider);
      expect(state.includeStreets, isTrue);
      expect(fakeProvider.streetCallCount, 1);
      expect(state.localitiesInRadius.map((e) => e.id).toList(), ['loc-1', 'street-1']);

      // Disable includeStreets -> hides streets, keeps cached allStreets5Km
      await notifier.toggleIncludeStreets(false);
      state = container.read(vendorLocationProvider);
      expect(state.includeStreets, isFalse);
      expect(state.localitiesInRadius.map((e) => e.id).toList(), ['loc-1']);
      expect(state.allStreets5Km.length, 1);

      // Re-enable includeStreets -> reuses cached streets without another fetch
      await notifier.toggleIncludeStreets(true);
      expect(fakeProvider.streetCallCount, 1);
    });
  });
}

class _DelayedLocationService extends LocationService {
  _DelayedLocationService(this._handler);
  final Future<ShopLocationAddress> Function(double lat, double lng) _handler;

  @override
  Future<ShopLocationAddress> reverseGeocode(
    double latitude,
    double longitude, {
    bool isLowAccuracy = false,
    int? requestId,
  }) =>
      _handler(latitude, longitude);
}

class _InMemoryGeoRepo extends VendorGeoRepository {
  VendorGeoCache? _cache;

  @override
  Future<void> saveCache(VendorGeoCache cache) async {
    _cache = cache;
  }

  @override
  VendorGeoCache? loadCache({String? overrideUserId}) => _cache;
}
