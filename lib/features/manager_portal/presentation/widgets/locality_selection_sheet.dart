import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/geospatial/geo_distance.dart';
import '../../../../core/geospatial/locality_models.dart';
import '../../../../core/geospatial/location_service.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/localization_provider.dart';
import '../providers/vendor_location_provider.dart';

/// Searchable multi-selection bottom sheet for dairy delivery localities within
/// the selected 1–5 km radius, with offline cache & manual pin fallback.
class LocalitySelectionSheet extends ConsumerStatefulWidget {
  const LocalitySelectionSheet({super.key});

  @override
  ConsumerState<LocalitySelectionSheet> createState() =>
      _LocalitySelectionSheetState();
}

class _LocalitySelectionSheetState
    extends ConsumerState<LocalitySelectionSheet> {
  static const Color _dark = Color(0xFF4A2E18);
  static const Color _mid = Color(0xFF7C5329);
  static const Color _bg = Color(0xFFFFFDF7);
  static const Color _gold = Color(0xFFF0DFB2);

  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final geo = ref.read(vendorLocationProvider);
      if (geo.hasConfirmedLocation &&
          geo.allLocalities5Km.isEmpty &&
          !geo.isLoadingLocalities) {
        ref.read(vendorLocationProvider.notifier).retryDiscovery();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _onRadiusSelected(int newRadiusKm) async {
    final geo = ref.read(vendorLocationProvider);
    if (geo.deliveryRadiusKm == newRadiusKm) return;

    final affected = geo.outOfRadiusSelections(newRadiusKm);
    if (affected.isNotEmpty) {
      final lang = ref.read(languageProvider);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _bg,
          title: Text(
            AppLocalizations.tr(lang, 'geo_radius_shrink_title'),
            style: GoogleFonts.fraunces(
              fontWeight: FontWeight.w700,
              color: _dark,
            ),
          ),
          content: Text(
            '${affected.length} ${AppLocalizations.tr(lang, 'geo_radius_shrink_msg')}',
            style: GoogleFonts.outfit(color: _mid),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                AppLocalizations.tr(lang, 'geo_cancel'),
                style: GoogleFonts.outfit(color: _mid),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: _dark),
              child: Text(
                AppLocalizations.tr(lang, 'geo_remove_confirm'),
                style: GoogleFonts.outfit(color: Colors.white),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    await ref
        .read(vendorLocationProvider.notifier)
        .setDeliveryRadius(newRadiusKm, removeOutOfRadius: true);
  }

  Future<void> _openManualLocalityPinDialog() async {
    final geo = ref.read(vendorLocationProvider);
    if (!geo.hasConfirmedLocation) return;
    final lang = ref.read(languageProvider);

    final nameCtrl = TextEditingController();
    var pinned = LatLng(geo.shopLatitude!, geo.shopLongitude!);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final dist = GeoDistance.distanceMeters(
            geo.shopLatitude!,
            geo.shopLongitude!,
            pinned.latitude,
            pinned.longitude,
          );
          final withinMax = dist <= GeoDistance.maxDeliveryRadiusMeters + 1.0;

          return AlertDialog(
            backgroundColor: _bg,
            title: Text(
              AppLocalizations.tr(lang, 'geo_add_missing_locality'),
              style: GoogleFonts.fraunces(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _dark,
              ),
            ),
            content: SizedBox(
              width: 320,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      style: GoogleFonts.outfit(color: _dark),
                      decoration: InputDecoration(
                        labelText: AppLocalizations.tr(
                          lang,
                          'geo_manual_locality_name',
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.tr(lang, 'geo_manual_locality_pin_hint'),
                      style: GoogleFonts.outfit(fontSize: 11.5, color: _mid),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 170,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: pinned,
                            initialZoom: 13.5,
                            onTap: (_, pt) =>
                                setDialogState(() => pinned = pt),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName:
                                  'com.example.vanthenda_paalkaran',
                            ),
                            CircleLayer(
                              circles: [
                                CircleMarker(
                                  point: LatLng(
                                    geo.shopLatitude!,
                                    geo.shopLongitude!,
                                  ),
                                  radius: 5000,
                                  useRadiusInMeter: true,
                                  color: _dark.withValues(alpha: 0.10),
                                  borderColor: _dark.withValues(alpha: 0.5),
                                  borderStrokeWidth: 1.5,
                                ),
                              ],
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: pinned,
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.location_pin,
                                    color: withinMax
                                        ? const Color(0xFF2E7D32)
                                        : const Color(0xFFB91C1C),
                                    size: 34,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      GeoDistance.formatKm(dist),
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: withinMax
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(AppLocalizations.tr(lang, 'geo_cancel')),
              ),
              ElevatedButton(
                onPressed: withinMax
                    ? () async {
                        if (nameCtrl.text.trim().isEmpty) return;
                        await ref
                            .read(vendorLocationProvider.notifier)
                            .addManualLocality(
                              name: nameCtrl.text.trim(),
                              latitude: pinned.latitude,
                              longitude: pinned.longitude,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                style: ElevatedButton.styleFrom(backgroundColor: _dark),
                child: Text(
                  AppLocalizations.tr(lang, 'geo_confirm_localities'),
                  style: GoogleFonts.outfit(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final geo = ref.watch(vendorLocationProvider);
    final lang = ref.watch(languageProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final filtered = geo.localitiesInRadius.where((l) {
      if (_query.isEmpty) return true;
      return l.name.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    final selectedSet = geo.selectedLocalityIds.toSet();
    final selectedItems = geo.selectedLocalities;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.82,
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    const Icon(Icons.map_rounded, color: _dark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.tr(lang, 'geo_select_localities'),
                            style: GoogleFonts.fraunces(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: _dark,
                            ),
                          ),
                          Text(
                            '${selectedItems.length} ${AppLocalizations.tr(lang, 'geo_selected_count')} · ${AppLocalizations.tr(lang, 'geo_straight_line_note')}',
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              color: _mid,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: _mid),
                    ),
                  ],
                ),
              ),
              // Radius Chips (1–5 km)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final km in [1, 2, 3, 4, 5])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text('$km km'),
                            selected: geo.deliveryRadiusKm == km,
                            selectedColor: _dark,
                            labelStyle: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: geo.deliveryRadiusKm == km
                                  ? Colors.white
                                  : _dark,
                            ),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: _gold),
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => _onRadiusSelected(km),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // Selected Chips
              if (selectedItems.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                  child: SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: selectedItems.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (_, i) {
                        final item = selectedItems[i];
                        return Chip(
                          label: Text(
                            '${item.name} (${GeoDistance.formatKm(item.distanceMeters)})',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _dark,
                            ),
                          ),
                          deleteIcon: const Icon(Icons.close, size: 15),
                          onDeleted: () => ref
                              .read(vendorLocationProvider.notifier)
                              .toggleLocality(item.id),
                          backgroundColor: const Color(0xFFFFF3AB),
                          side: const BorderSide(color: _gold),
                          visualDensity: VisualDensity.compact,
                        );
                      },
                    ),
                  ),
                ),
              // Search Bar + Optional "Include nearby streets" toggle
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v.trim()),
                      style: GoogleFonts.outfit(fontSize: 13.5, color: _dark),
                      decoration: InputDecoration(
                        hintText: AppLocalizations.tr(
                          lang,
                          'geo_search_localities',
                        ),
                        prefixIcon: const Icon(Icons.search_rounded, color: _mid),
                        isDense: true,
                        filled: true,
                        fillColor: Colors.white,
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
                    const SizedBox(height: 6),
                    FilterChip(
                      selected: geo.includeStreets,
                      label: Text(
                        AppLocalizations.tr(lang, 'geo_include_streets'),
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: geo.includeStreets ? Colors.white : _dark,
                        ),
                      ),
                      selectedColor: _dark,
                      checkmarkColor: Colors.white,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: _gold),
                      visualDensity: VisualDensity.compact,
                      onSelected: (val) => ref
                          .read(vendorLocationProvider.notifier)
                          .toggleIncludeStreets(val),
                    ),
                    if (geo.isLoadingStreets)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          color: _dark,
                          backgroundColor: _gold,
                        ),
                      ),
                  ],
                ),
              ),
              if (geo.isOfflineFallback)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Text(
                    AppLocalizations.tr(lang, 'geo_offline_cached'),
                    style: GoogleFonts.outfit(
                      fontSize: 11.5,
                      color: const Color(0xFF9A5B00),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              // Locality List
              Expanded(
                child: geo.isLoadingLocalities
                    ? const Center(
                        child: CircularProgressIndicator(color: _dark),
                      )
                    : filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    geo.errorType ==
                                            LocationErrorType.networkUnavailable
                                        ? AppLocalizations.tr(
                                            lang,
                                            'geo_offline_no_cache',
                                          )
                                        : geo.errorType ==
                                                LocationErrorType.timeout
                                            ? AppLocalizations.tr(
                                                lang,
                                                'geo_timeout',
                                              )
                                            : geo.errorType != null
                                                ? AppLocalizations.tr(
                                                    lang,
                                                    'geo_server_busy',
                                                  )
                                                : AppLocalizations.tr(
                                                    lang,
                                                    'geo_empty_localities',
                                                  ),
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      color: _mid,
                                    ),
                                  ),
                                  if (geo.errorType != null) ...[
                                    const SizedBox(height: 10),
                                    OutlinedButton.icon(
                                      onPressed: () => ref
                                          .read(vendorLocationProvider.notifier)
                                          .retryDiscovery(),
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 16,
                                        color: _dark,
                                      ),
                                      label: Text(
                                        AppLocalizations.tr(
                                          lang,
                                          'auth_action_retry',
                                        ),
                                        style: GoogleFonts.outfit(
                                          fontWeight: FontWeight.w600,
                                          color: _dark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1, color: _gold),
                            itemBuilder: (_, i) {
                              final LocalityItem loc = filtered[i];
                              final checked = selectedSet.contains(loc.id);
                              return CheckboxListTile(
                                value: checked,
                                activeColor: _dark,
                                controlAffinity:
                                    ListTileControlAffinity.trailing,
                                title: Text(
                                  loc.name,
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: _dark,
                                  ),
                                ),
                                subtitle: Text(
                                  '${loc.placeType} · ${GeoDistance.formatKm(loc.distanceMeters)}',
                                  style: GoogleFonts.outfit(
                                    fontSize: 11.5,
                                    color: _mid,
                                  ),
                                ),
                                onChanged: (_) => ref
                                    .read(vendorLocationProvider.notifier)
                                    .toggleLocality(loc.id),
                              );
                            },
                          ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextButton.icon(
                      onPressed: _openManualLocalityPinDialog,
                      icon: const Icon(
                        Icons.add_location_alt_outlined,
                        size: 18,
                        color: _dark,
                      ),
                      label: Text(
                        AppLocalizations.tr(lang, 'geo_add_missing_locality'),
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _dark,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        AppLocalizations.tr(lang, 'geo_confirm_localities'),
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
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
