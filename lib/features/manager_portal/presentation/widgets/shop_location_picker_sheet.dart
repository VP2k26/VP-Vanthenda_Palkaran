import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/geospatial/locality_models.dart';
import '../../../../core/geospatial/location_service.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/localization_provider.dart';
import '../providers/vendor_location_provider.dart';

/// Interactive Modern Heritage map picker for selecting the Dairy / Shop
/// coordinates via Current Location, Map Tap, or Address Search.
class ShopLocationPickerSheet extends ConsumerStatefulWidget {
  const ShopLocationPickerSheet({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialRadiusKm = 5,
    this.showMapTiles = true,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final int initialRadiusKm;
  final bool showMapTiles;

  @override
  ConsumerState<ShopLocationPickerSheet> createState() =>
      _ShopLocationPickerSheetState();
}

class _ShopLocationPickerSheetState
    extends ConsumerState<ShopLocationPickerSheet> {
  static const Color _dark = Color(0xFF4A2E18);
  static const Color _mid = Color(0xFF7C5329);
  static const Color _bg = Color(0xFFFFFDF7);
  static const Color _gold = Color(0xFFF0DFB2);

  late final MapController _mapController;
  final TextEditingController _searchCtrl = TextEditingController();

  late LatLng _pin;
  late int _radiusKm;
  ShopLocationAddress? _previewAddress;
  List<ShopLocationAddress> _searchResults = const [];
  bool _isBusy = false;
  bool _isSearching = false;
  String? _statusMessage;
  bool _isWarning = false;
  int _geocodeSeq = 0;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _pin = LatLng(
      widget.initialLatitude ?? 13.0588,
      widget.initialLongitude ?? 80.2756,
    );
    _radiusKm = widget.initialRadiusKm.clamp(1, 5);
    _scheduleReverseGeocode(_pin, immediate: true);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _scheduleReverseGeocode(
    LatLng point, {
    bool isLowAccuracy = false,
    bool immediate = false,
  }) {
    _debounceTimer?.cancel();
    final reqId = ++_geocodeSeq;
    if (kDebugMode) {
      debugPrint('[MAP] Location selected (seq=$reqId)');
    }
    setState(() {
      _isBusy = true;
      _previewAddress = null;
      _statusMessage = null;
      _isWarning = false;
    });

    if (immediate) {
      _reverseGeocodePin(point, reqId: reqId, isLowAccuracy: isLowAccuracy);
    } else {
      _debounceTimer = Timer(const Duration(milliseconds: 220), () {
        if (!mounted || reqId != _geocodeSeq) return;
        _reverseGeocodePin(point, reqId: reqId, isLowAccuracy: isLowAccuracy);
      });
    }
  }

  Future<void> _reverseGeocodePin(
    LatLng point, {
    required int reqId,
    bool isLowAccuracy = false,
  }) async {
    try {
      final addr = await ref.read(locationServiceProvider).reverseGeocode(
            point.latitude,
            point.longitude,
            isLowAccuracy: isLowAccuracy,
            requestId: reqId,
          );
      if (!mounted || reqId != _geocodeSeq) return;
      setState(() {
        _previewAddress = addr;
        _isBusy = false;
        if (isLowAccuracy) {
          final lang = ref.read(languageProvider);
          _statusMessage = AppLocalizations.tr(lang, 'geo_low_accuracy_warn');
          _isWarning = true;
        }
      });
    } on LocationFailure catch (e) {
      if (!mounted || reqId != _geocodeSeq) return;
      setState(() {
        _isBusy = false;
        // Never show a stale address against a new pin on network/timeout error
        _previewAddress = ShopLocationAddress(
          formattedAddress:
              '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
          locality: '',
          city: '',
          state: '',
          pincode: '',
          latitude: point.latitude,
          longitude: point.longitude,
          isLowAccuracy: isLowAccuracy,
        );
        _statusMessage = _localizeLocationError(e.type);
        _isWarning = true;
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    FocusScope.of(context).unfocus();
    _debounceTimer?.cancel();
    final gpsReqId = ++_geocodeSeq;
    setState(() {
      _isBusy = true;
      _previewAddress = null;
      _statusMessage = null;
      _isWarning = false;
    });
    try {
      final fix = await ref.read(locationServiceProvider).getCurrentLocation();
      // If user tapped the map manually while GPS was resolving, do not overwrite
      if (!mounted || gpsReqId != _geocodeSeq) return;
      final next = LatLng(fix.latitude, fix.longitude);
      setState(() => _pin = next);
      if (kDebugMode) {
        debugPrint('[MAP] Coordinates updated from GPS (seq=$gpsReqId)');
      }
      _mapController.move(next, 14.5);
      await _reverseGeocodePin(
        next,
        reqId: gpsReqId,
        isLowAccuracy: fix.isLowAccuracy,
      );
    } on LocationFailure catch (e) {
      if (!mounted || gpsReqId != _geocodeSeq) return;
      setState(() {
        _isBusy = false;
        _statusMessage = _localizeLocationError(e.type);
        _isWarning = true;
      });
    }
  }

  Future<void> _searchAddress() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSearching = true;
      _statusMessage = null;
    });
    try {
      final results =
          await ref.read(locationServiceProvider).searchAddress(query);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } on LocationFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _statusMessage = _localizeLocationError(e.type);
        _isWarning = true;
      });
    }
  }

  String _localizeLocationError(LocationErrorType type) {
    final lang = ref.read(languageProvider);
    switch (type) {
      case LocationErrorType.gpsDisabled:
        return AppLocalizations.tr(lang, 'geo_gps_disabled');
      case LocationErrorType.permissionDenied:
        return AppLocalizations.tr(lang, 'geo_perm_denied');
      case LocationErrorType.permissionPermanentlyDenied:
        return AppLocalizations.tr(lang, 'geo_perm_forever');
      case LocationErrorType.timeout:
        return AppLocalizations.tr(lang, 'geo_timeout');
      case LocationErrorType.networkUnavailable:
        return AppLocalizations.tr(lang, 'geo_offline_no_cache');
      case LocationErrorType.notFound:
      case LocationErrorType.unknown:
        return AppLocalizations.tr(lang, 'geo_empty_localities');
    }
  }

  void _confirm() {
    if (_isBusy) return;
    final preview = _previewAddress;
    final coordsMatch = preview != null &&
        (preview.latitude - _pin.latitude).abs() < 1e-4 &&
        (preview.longitude - _pin.longitude).abs() < 1e-4;
    final addr = coordsMatch
        ? preview
        : ShopLocationAddress(
            formattedAddress:
                '${_pin.latitude.toStringAsFixed(5)}, ${_pin.longitude.toStringAsFixed(5)}',
            locality: '',
            city: '',
            state: '',
            pincode: '',
            latitude: _pin.latitude,
            longitude: _pin.longitude,
          );
    if (kDebugMode) {
      debugPrint('[NAVIGATION] Selection returned (seq=$_geocodeSeq)');
    }
    Navigator.of(context).pop({'address': addr, 'radiusKm': _radiusKm});
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.86,
          decoration: const BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    const Icon(Icons.storefront_rounded, color: _dark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppLocalizations.tr(lang, 'geo_pick_location_title'),
                        style: GoogleFonts.fraunces(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: _mid),
                    ),
                  ],
                ),
              ),
              // Search Address + Use Current Location
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchAddress(),
                        style: GoogleFonts.outfit(fontSize: 13.5, color: _dark),
                        decoration: InputDecoration(
                          hintText: AppLocalizations.tr(
                            lang,
                            'geo_search_address_hint',
                          ),
                          hintStyle: GoogleFonts.outfit(
                            fontSize: 13,
                            color: _mid.withValues(alpha: 0.6),
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: _mid,
                            size: 20,
                          ),
                          suffixIcon: _isSearching
                              ? const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _dark,
                                    ),
                                  ),
                                )
                              : IconButton(
                                  icon: const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: _dark,
                                    size: 18,
                                  ),
                                  onPressed: _searchAddress,
                                ),
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _gold),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _gold),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: AppLocalizations.tr(
                        lang,
                        'geo_use_current_location',
                      ),
                      child: InkWell(
                        onTap: _isBusy ? null : _useCurrentLocation,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3AB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _gold),
                          ),
                          child: const Icon(
                            Icons.my_location_rounded,
                            color: _dark,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_searchResults.isNotEmpty)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  constraints: const BoxConstraints(maxHeight: 130),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _gold),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _searchResults.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: _gold),
                    itemBuilder: (_, i) {
                      final item = _searchResults[i];
                      return ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: _dark,
                        ),
                        title: Text(
                          item.formattedAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(fontSize: 12, color: _dark),
                        ),
                        onTap: () {
                          _debounceTimer?.cancel();
                          _geocodeSeq++;
                          final next = LatLng(item.latitude, item.longitude);
                          setState(() {
                            _pin = next;
                            _previewAddress = item;
                            _searchResults = const [];
                            _isBusy = false;
                            _statusMessage = null;
                          });
                          if (kDebugMode) {
                            debugPrint(
                              '[MAP] Location selected via search (seq=$_geocodeSeq)',
                            );
                          }
                          _mapController.move(next, 14.5);
                        },
                      );
                    },
                  ),
                ),
              if (_statusMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: Row(
                    children: [
                      Icon(
                        _isWarning
                            ? Icons.warning_amber_rounded
                            : Icons.info_outline_rounded,
                        size: 15,
                        color: const Color(0xFFB45309),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            color: const Color(0xFF9A3412),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _isBusy
                            ? null
                            : () => _scheduleReverseGeocode(
                                _pin,
                                immediate: true,
                              ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 28),
                        ),
                        child: Text(
                          AppLocalizations.tr(lang, 'auth_action_retry'),
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _dark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              // Interactive Map + Coverage Circle
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _pin,
                            initialZoom: 13.5,
                            onTap: (_, point) {
                              setState(() {
                                _pin = point;
                                _searchResults = const [];
                              });
                              _scheduleReverseGeocode(point);
                            },
                          ),
                          children: [
                            if (widget.showMapTiles)
                              TileLayer(
                                urlTemplate:
                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName:
                                    'com.example.vanthenda_paalkaran',
                              ),
                            CircleLayer(
                              circles: [
                                CircleMarker(
                                  point: _pin,
                                  radius: _radiusKm * 1000.0,
                                  useRadiusInMeter: true,
                                  color: _dark.withValues(alpha: 0.14),
                                  borderColor: _dark.withValues(alpha: 0.65),
                                  borderStrokeWidth: 2,
                                ),
                              ],
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: _pin,
                                  width: 44,
                                  height: 44,
                                  child: const Icon(
                                    Icons.location_pin,
                                    color: Color(0xFFB91C1C),
                                    size: 42,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              AppLocalizations.tr(lang, 'geo_osm_attribution'),
                              style: GoogleFonts.outfit(
                                fontSize: 9.5,
                                color: _mid,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Radius Quick Selector + Address Preview + Confirm
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${AppLocalizations.tr(lang, 'geo_delivery_radius')}:',
                          style: GoogleFonts.outfit(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _dark,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final km in [1, 2, 3, 4, 5])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text('$km km'),
                                      selected: _radiusKm == km,
                                      selectedColor: _dark,
                                      labelStyle: GoogleFonts.outfit(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _radiusKm == km
                                            ? Colors.white
                                            : _dark,
                                      ),
                                      backgroundColor: Colors.white,
                                      side: const BorderSide(color: _gold),
                                      visualDensity: VisualDensity.compact,
                                      onSelected: (_) =>
                                          setState(() => _radiusKm = km),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isBusy
                          ? '...'
                          : (_previewAddress?.formattedAddress ?? ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _dark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _isBusy ? null : _confirm,
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        AppLocalizations.tr(lang, 'geo_confirm_location'),
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
