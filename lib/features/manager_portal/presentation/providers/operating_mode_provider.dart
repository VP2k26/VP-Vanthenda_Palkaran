import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/database/supabase_service.dart';
import '../../../../core/geospatial/locality_models.dart';
import 'vendor_location_provider.dart';

class VendorProfileSaveResult {
  final bool localSaved;
  final bool remoteSynced;
  final bool pendingSync;
  final int revision;
  final String? errorMessageKey;

  const VendorProfileSaveResult({
    required this.localSaved,
    required this.remoteSynced,
    required this.pendingSync,
    required this.revision,
    this.errorMessageKey,
  });
}

enum BusinessOperatingMode {
  solo, // Single person / Owner delivers themselves
  team, // Multi-user / Has delivery staff
}

enum Gender { male, female, other }

enum BusinessType { soleProprietor, partnership, company }

enum PaymentCycle { daily, weekly, monthly }

class BusinessProfileState {
  // ── Section 1: Personal Profile ──────────────────────────────────
  final String ownerName;
  final String email;
  final String phone;
  final int? age;
  final Gender gender;
  final String preferredLanguage;

  // ── Section 2: Business Details ──────────────────────────────────
  final String dairyName;
  final BusinessType businessType;
  final String address;
  final String routeArea;
  final double? latitude;
  final double? longitude;
  final int deliveryRadiusKm;
  final String city;
  final String pincode;
  final List<LocalityItem> selectedLocalities;
  final String workingHoursFrom;
  final String workingHoursTo;
  final String eveningHoursFrom;
  final String eveningHoursTo;
  final List<int> deliveryDays; // 0=Mon … 6=Sun
  final BusinessOperatingMode operatingMode;
  final String fssaiLicense;
  final String gstNumber;

  // ── Section 3: Products, Rates & Payments ────────────────────────
  final double cowMilkRate;
  final double buffaloMilkRate;
  final List<Map<String, dynamic>> extraMilkTypes; // [{name, rate}]
  final List<String> packSizes; // ['250ml','500ml','1L','2L']
  final double minOrderLiters;
  final String upiId;
  final PaymentCycle paymentCycle;
  final bool latePaymentReminder;

  const BusinessProfileState({
    // Personal
    this.ownerName = '',
    this.email = '',
    this.phone = '',
    this.age,
    this.gender = Gender.male,
    this.preferredLanguage = 'Tamil',
    // Business
    this.dairyName = '',
    this.businessType = BusinessType.soleProprietor,
    this.address = '',
    this.routeArea = '',
    this.latitude,
    this.longitude,
    this.deliveryRadiusKm = 5,
    this.city = '',
    this.pincode = '',
    this.selectedLocalities = const [],
    this.workingHoursFrom = '05:00 AM',
    this.workingHoursTo = '09:00 AM',
    this.eveningHoursFrom = '04:30 PM',
    this.eveningHoursTo = '07:30 PM',
    this.deliveryDays = const [0, 1, 2, 3, 4, 5, 6],
    this.operatingMode = BusinessOperatingMode.solo,
    this.fssaiLicense = '',
    this.gstNumber = '',
    // Products & Payments
    this.cowMilkRate = 54.0,
    this.buffaloMilkRate = 64.0,
    this.extraMilkTypes = const [],
    this.packSizes = const ['500ml', '1L'],
    this.minOrderLiters = 0.5,
    this.upiId = '',
    this.paymentCycle = PaymentCycle.monthly,
    this.latePaymentReminder = true,
  });

  bool get isSolo => operatingMode == BusinessOperatingMode.solo;

  BusinessProfileState copyWith({
    String? ownerName,
    String? email,
    String? phone,
    int? age,
    Gender? gender,
    String? preferredLanguage,
    String? dairyName,
    BusinessType? businessType,
    String? address,
    String? routeArea,
    double? latitude,
    double? longitude,
    int? deliveryRadiusKm,
    String? city,
    String? pincode,
    List<LocalityItem>? selectedLocalities,
    String? workingHoursFrom,
    String? workingHoursTo,
    String? eveningHoursFrom,
    String? eveningHoursTo,
    List<int>? deliveryDays,
    BusinessOperatingMode? operatingMode,
    String? fssaiLicense,
    String? gstNumber,
    double? cowMilkRate,
    double? buffaloMilkRate,
    List<Map<String, dynamic>>? extraMilkTypes,
    List<String>? packSizes,
    double? minOrderLiters,
    String? upiId,
    PaymentCycle? paymentCycle,
    bool? latePaymentReminder,
  }) {
    return BusinessProfileState(
      ownerName: ownerName ?? this.ownerName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      dairyName: dairyName ?? this.dairyName,
      businessType: businessType ?? this.businessType,
      address: address ?? this.address,
      routeArea: routeArea ?? this.routeArea,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      deliveryRadiusKm: deliveryRadiusKm ?? this.deliveryRadiusKm,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      selectedLocalities: selectedLocalities ?? this.selectedLocalities,
      workingHoursFrom: workingHoursFrom ?? this.workingHoursFrom,
      workingHoursTo: workingHoursTo ?? this.workingHoursTo,
      eveningHoursFrom: eveningHoursFrom ?? this.eveningHoursFrom,
      eveningHoursTo: eveningHoursTo ?? this.eveningHoursTo,
      deliveryDays: deliveryDays ?? this.deliveryDays,
      operatingMode: operatingMode ?? this.operatingMode,
      fssaiLicense: fssaiLicense ?? this.fssaiLicense,
      gstNumber: gstNumber ?? this.gstNumber,
      cowMilkRate: cowMilkRate ?? this.cowMilkRate,
      buffaloMilkRate: buffaloMilkRate ?? this.buffaloMilkRate,
      extraMilkTypes: extraMilkTypes ?? this.extraMilkTypes,
      packSizes: packSizes ?? this.packSizes,
      minOrderLiters: minOrderLiters ?? this.minOrderLiters,
      upiId: upiId ?? this.upiId,
      paymentCycle: paymentCycle ?? this.paymentCycle,
      latePaymentReminder: latePaymentReminder ?? this.latePaymentReminder,
    );
  }

  Map<String, dynamic> toVendorRow(String userId) => {
    'user_id': userId,
    'business_name': dairyName.isEmpty ? 'My Dairy' : dairyName,
    'owner_name': ownerName.isEmpty ? 'Manager' : ownerName,
    'email': email,
    'phone': phone,
    'age': age,
    'gender': gender.name,
    'preferred_language': preferredLanguage,
    'business_type': businessType.name,
    'address': address,
    'route_area': routeArea,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    'delivery_radius_km': deliveryRadiusKm.clamp(1, 5),
    if (city.isNotEmpty) 'city': city,
    if (pincode.isNotEmpty) 'pincode': pincode,
    'working_hours_from': workingHoursFrom,
    'working_hours_to': workingHoursTo,
    'evening_hours_from': eveningHoursFrom,
    'evening_hours_to': eveningHoursTo,
    'delivery_days': deliveryDays,
    'operating_mode': operatingMode.name,
    'fssai_license': fssaiLicense,
    'gst_number': gstNumber,
    'cow_milk_rate': cowMilkRate,
    'buffalo_milk_rate': buffaloMilkRate,
    'extra_milk_types': extraMilkTypes,
    'pack_sizes': packSizes,
    'min_order_liters': minOrderLiters,
    'upi_id': upiId,
    'payment_cycle': paymentCycle.name,
    'late_payment_reminder': latePaymentReminder,
  };

  factory BusinessProfileState.fromVendorRow(Map<String, dynamic> row) {
    T parseEnum<T extends Enum>(List<T> values, Object? raw, T fallback) {
      if (raw is String) {
        for (final v in values) {
          if (v.name == raw) return v;
        }
      }
      return fallback;
    }

    final rawDays = row['delivery_days'] as List<dynamic>?;
    final rawPacks = row['pack_sizes'] as List<dynamic>?;
    final rawExtras = row['extra_milk_types'] as List<dynamic>?;

    return BusinessProfileState(
      ownerName: row['owner_name'] as String? ?? '',
      email: row['email'] as String? ?? '',
      phone: row['phone'] as String? ?? '',
      age: (row['age'] as num?)?.toInt(),
      gender: parseEnum(Gender.values, row['gender'], Gender.male),
      preferredLanguage: row['preferred_language'] as String? ?? 'Tamil',
      dairyName: row['business_name'] as String? ?? '',
      businessType: parseEnum(
        BusinessType.values,
        row['business_type'],
        BusinessType.soleProprietor,
      ),
      address: row['address'] as String? ?? '',
      routeArea: row['route_area'] as String? ?? '',
      latitude: (row['latitude'] as num?)?.toDouble(),
      longitude: (row['longitude'] as num?)?.toDouble(),
      deliveryRadiusKm: (row['delivery_radius_km'] as num?)?.toInt() ?? 5,
      city: row['city'] as String? ?? '',
      pincode: row['pincode'] as String? ?? '',
      workingHoursFrom: row['working_hours_from'] as String? ?? '05:00 AM',
      workingHoursTo: row['working_hours_to'] as String? ?? '09:00 AM',
      eveningHoursFrom: row['evening_hours_from'] as String? ?? '04:30 PM',
      eveningHoursTo: row['evening_hours_to'] as String? ?? '07:30 PM',
      deliveryDays:
          rawDays?.map((e) => (e as num).toInt()).toList() ??
          const [0, 1, 2, 3, 4, 5, 6],
      operatingMode: parseEnum(
        BusinessOperatingMode.values,
        row['operating_mode'],
        BusinessOperatingMode.solo,
      ),
      fssaiLicense: row['fssai_license'] as String? ?? '',
      gstNumber: row['gst_number'] as String? ?? '',
      cowMilkRate: (row['cow_milk_rate'] as num?)?.toDouble() ?? 54.0,
      buffaloMilkRate: (row['buffalo_milk_rate'] as num?)?.toDouble() ?? 64.0,
      extraMilkTypes:
          rawExtras?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ??
          const [],
      packSizes:
          rawPacks?.map((e) => e.toString()).toList() ?? const ['500ml', '1L'],
      minOrderLiters: (row['min_order_liters'] as num?)?.toDouble() ?? 0.5,
      upiId: row['upi_id'] as String? ?? '',
      paymentCycle: parseEnum(
        PaymentCycle.values,
        row['payment_cycle'],
        PaymentCycle.monthly,
      ),
      latePaymentReminder: row['late_payment_reminder'] as bool? ?? true,
    );
  }

  bool get hasBusinessDetails =>
      dairyName.trim().isNotEmpty ||
      address.trim().isNotEmpty ||
      upiId.trim().isNotEmpty;
}

class VendorProfileRepository {
  static const Duration _remoteTimeout = Duration(seconds: 6);

  String _hiveKey(String userId) => 'vendor_profile_$userId';
  String _pendingSyncKey(String userId) =>
      'vendor_profile_pending_sync_$userId';
  String _revisionKey(String userId) => 'vendor_profile_revision_$userId';
  String _syncedRevisionKey(String userId) =>
      'vendor_profile_synced_revision_$userId';
  String _pendingEmailKey(String email) =>
      'pending_vendor_profile_${email.trim().toLowerCase()}';

  /// Persists a manager's 3-step setup locally by email before email
  /// verification / first login creates an authenticated userId.
  Future<void> savePendingProfileForEmail(
    String email,
    BusinessProfileState profile,
  ) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return;
    try {
      if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
        await Hive.box(AppConfig.hiveSettingsBox).put(
          _pendingEmailKey(normalized),
          profile.toVendorRow('pending'),
        );
      }
    } catch (e) {
      debugPrint('Hive pending vendor profile save error: $e');
    }
  }

  Future<bool> saveProfile(
    BusinessProfileState profile, {
    String? overrideUserId,
  }) async {
    final result = await saveProfileDetailed(
      profile,
      overrideUserId: overrideUserId,
    );
    return result.remoteSynced;
  }

  /// Saves locally to Hive with a monotonic revision number FIRST, then
  /// attempts remote Supabase sync. An earlier upload never clears the
  /// pending flag if a newer local revision was saved mid-flight.
  Future<VendorProfileSaveResult> saveProfileDetailed(
    BusinessProfileState profile, {
    String? overrideUserId,
    bool preserveExistingRevision = false,
  }) async {
    String? userId = overrideUserId;
    if (userId == null) {
      try {
        userId = SupabaseService.currentUserId;
      } catch (_) {
        userId = null;
      }
    }
    if (userId == null || userId.isEmpty) {
      return const VendorProfileSaveResult(
        localSaved: false,
        remoteSynced: false,
        pendingSync: false,
        revision: 0,
        errorMessageKey: 'auth_err_session_msg',
      );
    }

    final row = profile.toVendorRow(userId);
    bool localSaved = false;
    int revision = 1;

    // 1. Persist locally + monotonic revision before attempting network
    try {
      if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
        final box = Hive.box(AppConfig.hiveSettingsBox);
        final currentRev = (box.get(_revisionKey(userId)) as int?) ?? 0;
        revision = preserveExistingRevision && currentRev > 0
            ? currentRev
            : currentRev + 1;
        await box.put(_hiveKey(userId), row);
        await box.put(_revisionKey(userId), revision);
        await box.put(_pendingSyncKey(userId), true);
        localSaved = true;
      }
    } catch (e) {
      debugPrint('Hive vendor profile cache error: ${e.runtimeType}');
    }

    // 2. Persist to Supabase scoped to this manager's user_id
    try {
      if (SupabaseService.isInitialized &&
          (SupabaseService.auth.currentSession?.isExpired ?? false)) {
        try {
          await SupabaseService.auth.refreshSession().timeout(_remoteTimeout);
        } catch (_) {}
      }

      final existing = await SupabaseService.client
          .from('vendors')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle()
          .timeout(_remoteTimeout);

      Future<Map<String, dynamic>> writeVendorRow(
        Map<String, dynamic> payload,
      ) {
        if (existing != null && existing['id'] != null) {
          return SupabaseService.client
              .from('vendors')
              .update(payload)
              .eq('user_id', userId!)
              .select('id')
              .single()
              .timeout(_remoteTimeout);
        }
        return SupabaseService.client
            .from('vendors')
            .insert(payload)
            .select('id')
            .single()
            .timeout(_remoteTimeout);
      }

      Map<String, dynamic> savedVendor;
      try {
        savedVendor = await writeVendorRow(row);
      } on PostgrestException catch (e) {
        if (kDebugMode) {
          debugPrint(
            '[PROFILE] Full vendor write failed (${e.code}): ${e.message}; trying legacy fallback',
          );
        }
        // Fallback 1: without Phase 4 geospatial columns
        final legacyRow = Map<String, dynamic>.from(row)
          ..remove('latitude')
          ..remove('longitude')
          ..remove('delivery_radius_km')
          ..remove('city')
          ..remove('pincode');
        try {
          savedVendor = await writeVendorRow(legacyRow);
        } on PostgrestException catch (e2) {
          if (kDebugMode) {
            debugPrint(
              '[PROFILE] Legacy vendor write failed (${e2.code}): ${e2.message}; trying core columns',
            );
          }
          // Fallback 2: guaranteed base public.vendors columns only
          final coreRow = <String, dynamic>{
            'user_id': userId,
            'business_name': row['business_name'],
            'owner_name': row['owner_name'],
            'address': row['address'],
            'phone': row['phone'],
            'upi_id': row['upi_id'],
            'gst_number': row['gst_number'],
          };
          savedVendor = await writeVendorRow(coreRow);
        }
      }

      final vendorId = savedVendor['id'] as String;

      // 3. Only clear pending_sync if no newer local revision occurred mid-upload
      bool stillPending = false;
      if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
        final box = Hive.box(AppConfig.hiveSettingsBox);
        final latestRev = (box.get(_revisionKey(userId)) as int?) ?? revision;
        if (latestRev == revision) {
          await box.delete(_pendingSyncKey(userId));
          await box.put(_syncedRevisionKey(userId), revision);
          if (kDebugMode) {
            debugPrint('[PROFILE] Remote sync confirmed (rev=$revision)');
          }
        } else {
          stillPending = true;
          if (kDebugMode) {
            debugPrint(
              '[PROFILE] Newer local revision ($latestRev > $revision) kept pending',
            );
          }
        }
      }

      if (profile.selectedLocalities.isNotEmpty) {
        try {
          await VendorGeoRepository().syncDeliveryAreas(
            vendorId: vendorId,
            selectedLocalities: profile.selectedLocalities,
            primaryLocalityName: profile.selectedLocalities.first.name,
          );
        } catch (e) {
          debugPrint('Supabase delivery areas sync error: ${e.runtimeType}');
        }
      }

      try {
        await SupabaseService.client
            .from('vendor_settings')
            .upsert({
              'vendor_id': vendorId,
              'default_language': profile.preferredLanguage == 'English'
                  ? 'en'
                  : 'ta',
            }, onConflict: 'vendor_id')
            .timeout(_remoteTimeout);
      } catch (e) {
        debugPrint('Supabase vendor_settings sync error: ${e.runtimeType}');
      }

      try {
        await SupabaseService.client
            .from('milk_types')
            .upsert([
              {
                'vendor_id': vendorId,
                'name': 'Cow Milk',
                'price_per_liter': profile.cowMilkRate,
                'is_active': true,
              },
              {
                'vendor_id': vendorId,
                'name': 'Buffalo Milk',
                'price_per_liter': profile.buffaloMilkRate,
                'is_active': true,
              },
            ], onConflict: 'vendor_id,name')
            .timeout(_remoteTimeout);
      } catch (e) {
        debugPrint('Supabase milk_types sync error: ${e.runtimeType}');
      }

      return VendorProfileSaveResult(
        localSaved: localSaved,
        remoteSynced: true,
        pendingSync: stillPending,
        revision: revision,
      );
    } on PostgrestException catch (e) {
      debugPrint(
        'Supabase vendor profile sync error (${e.code}): ${e.message}',
      );
      return VendorProfileSaveResult(
        localSaved: localSaved,
        remoteSynced: false,
        pendingSync: localSaved,
        revision: revision,
        errorMessageKey: 'offline_saved_on_device',
      );
    } catch (e) {
      debugPrint('Supabase vendor profile sync error: ${e.runtimeType}');
      return VendorProfileSaveResult(
        localSaved: localSaved,
        remoteSynced: false,
        pendingSync: localSaved,
        revision: revision,
        errorMessageKey: 'offline_saved_on_device',
      );
    }
  }

  /// Local-first profile loader: reads Hive immediately with zero network wait.
  /// Safely migrates an email-keyed pending signup draft into user-scoped Hive
  /// storage without deleting the draft until remote persistence is confirmed.
  BusinessProfileState? loadLocalProfile({
    String? overrideUserId,
    String? overrideEmail,
  }) {
    String? userId = overrideUserId;
    String? userEmail = overrideEmail;
    if (userId == null) {
      try {
        userId = SupabaseService.currentUserId;
        userEmail ??= SupabaseService.auth.currentUser?.email;
      } catch (_) {
        userId = null;
      }
    }
    if (userId == null || userId.isEmpty) return null;

    BusinessProfileState? localProfile;
    if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
      final box = Hive.box(AppConfig.hiveSettingsBox);
      try {
        final raw = box.get(_hiveKey(userId));
        if (raw is Map) {
          localProfile = BusinessProfileState.fromVendorRow(
            Map<String, dynamic>.from(raw),
          );
        }
      } catch (e) {
        debugPrint('Hive vendor profile read error: ${e.runtimeType}');
      }

      // Check pending email-keyed signup draft without deleting it yet
      if (userEmail != null && userEmail.isNotEmpty) {
        try {
          final pendingKey = _pendingEmailKey(userEmail);
          final pending = box.get(pendingKey);
          if (pending is Map) {
            final draft = BusinessProfileState.fromVendorRow(
              Map<String, dynamic>.from(pending),
            );
            final draftEmail = draft.email.trim().toLowerCase();
            final authEmail = userEmail.trim().toLowerCase();
            final belongsToUser =
                draftEmail.isEmpty || draftEmail == authEmail;
            // Never overwrite an existing complete user-scoped business profile
            if (belongsToUser &&
                (localProfile == null || !localProfile.hasBusinessDetails)) {
              localProfile = draft;
              box.put(_hiveKey(userId), draft.toVendorRow(userId));
              box.put(_pendingSyncKey(userId), true);
            }
          }
        } catch (e) {
          debugPrint('Pending draft local read error: ${e.runtimeType}');
        }
      }
    }

    if (localProfile != null) {
      if (kDebugMode) {
        debugPrint('[PROFILE] Cached business profile loaded');
      }
      return localProfile;
    }

    // Fallback to auth metadata only for identity fields when no local profile exists
    try {
      final user = SupabaseService.auth.currentUser;
      if (user != null && user.id == userId) {
        final meta = user.userMetadata ?? const <String, dynamic>{};
        return BusinessProfileState(
          ownerName: meta['username']?.toString() ?? '',
          email: user.email ?? '',
          phone: meta['phone']?.toString() ?? user.phone ?? '',
        );
      }
    } catch (_) {}

    return null;
  }

  /// Synchronizes pending local changes and/or fetches remote updates in a
  /// bounded operation. Protects pending local edits and checks account match.
  Future<BusinessProfileState?> refreshRemoteProfile({
    String? overrideUserId,
    String? overrideEmail,
  }) async {
    String? userId = overrideUserId;
    String? userEmail = overrideEmail;
    if (userId == null) {
      try {
        userId = SupabaseService.currentUserId;
        userEmail ??= SupabaseService.auth.currentUser?.email;
      } catch (_) {
        userId = null;
      }
    }
    if (userId == null || userId.isEmpty) return null;

    final box = Hive.isBoxOpen(AppConfig.hiveSettingsBox)
        ? Hive.box(AppConfig.hiveSettingsBox)
        : null;

    // 1. Migrate pending email-keyed draft ONLY if remote write succeeds
    if (box != null && userEmail != null && userEmail.isNotEmpty) {
      try {
        final pendingKey = _pendingEmailKey(userEmail);
        final pending = box.get(pendingKey);
        if (pending is Map) {
          final existingRaw = box.get(_hiveKey(userId));
          final existing = existingRaw is Map
              ? BusinessProfileState.fromVendorRow(
                  Map<String, dynamic>.from(existingRaw),
                )
              : null;
          final draft = BusinessProfileState.fromVendorRow(
            Map<String, dynamic>.from(pending),
          );
          final targetToSync =
              (existing != null && existing.hasBusinessDetails)
                  ? existing
                  : draft;

          final res = await saveProfileDetailed(
            targetToSync,
            overrideUserId: userId,
            preserveExistingRevision: true,
          );
          if (res.remoteSynced &&
              (SupabaseService.currentUserId == null ||
                  SupabaseService.currentUserId == userId)) {
            await box.delete(pendingKey);
          }
          return targetToSync;
        }
      } catch (e) {
        debugPrint('Pending vendor profile migration error: ${e.runtimeType}');
      }
    }

    // 2. Push pending local edits before reading remote
    if (box != null) {
      try {
        final isPendingSync = box.get(_pendingSyncKey(userId)) == true;
        final cached = box.get(_hiveKey(userId));
        if (isPendingSync && cached is Map) {
          final localProfile = BusinessProfileState.fromVendorRow(
            Map<String, dynamic>.from(cached),
          );
          await saveProfileDetailed(
            localProfile,
            overrideUserId: userId,
            preserveExistingRevision: true,
          );
          return localProfile;
        }
      } catch (e) {
        debugPrint('Pending local vendor sync error: ${e.runtimeType}');
      }
    }

    // 3. Fetch remote row with bounded timeout & stale/account-switch guards
    try {
      final revBeforeFetch =
          (box?.get(_revisionKey(userId)) as int?) ?? 0;
      final row = await SupabaseService.client
          .from('vendors')
          .select()
          .eq('user_id', userId)
          .maybeSingle()
          .timeout(_remoteTimeout);

      // Account switch guard
      final activeId = SupabaseService.currentUserId;
      if (activeId != null && activeId != userId) {
        return null;
      }

      // Stale response / concurrent local edit guard
      final isNowPending = box?.get(_pendingSyncKey(userId)) == true;
      final revAfterFetch =
          (box?.get(_revisionKey(userId)) as int?) ?? 0;
      if (isNowPending || revAfterFetch != revBeforeFetch) {
        if (kDebugMode) {
          debugPrint('[PROFILE] Pending changes protected against remote overwrite');
        }
        final cached = box?.get(_hiveKey(userId));
        if (cached is Map) {
          return BusinessProfileState.fromVendorRow(
            Map<String, dynamic>.from(cached),
          );
        }
        return null;
      }

      if (row != null) {
        final profile = BusinessProfileState.fromVendorRow(row);
        if (box != null) {
          await box.put(_hiveKey(userId), row);
        }
        return profile;
      }

      // Scenario 1: Remote row missing — NEVER delete an existing complete local profile
      if (box != null) {
        final cached = box.get(_hiveKey(userId));
        if (cached is Map) {
          final existing = BusinessProfileState.fromVendorRow(
            Map<String, dynamic>.from(cached),
          );
          if (existing.hasBusinessDetails) {
            await box.put(_pendingSyncKey(userId), true);
            return existing;
          }
        }
      }

      // Scenario 4: No business profile anywhere; initialize identity from auth metadata
      final user = SupabaseService.auth.currentUser;
      if (user != null && user.id == userId) {
        final meta = user.userMetadata ?? const <String, dynamic>{};
        return BusinessProfileState(
          ownerName: meta['username']?.toString() ?? '',
          email: user.email ?? '',
          phone: meta['phone']?.toString() ?? user.phone ?? '',
        );
      }
      return null;
    } catch (e) {
      debugPrint('Supabase vendor profile load error: ${e.runtimeType}');
      return loadLocalProfile(
        overrideUserId: userId,
        overrideEmail: userEmail,
      );
    }
  }

  /// Local-first entry point: returns local profile immediately if available,
  /// otherwise performs bounded remote check.
  Future<BusinessProfileState?> loadProfile() async {
    final local = loadLocalProfile();
    if (local != null && local.hasBusinessDetails) {
      return local;
    }
    return (await refreshRemoteProfile()) ?? local;
  }
}

final vendorProfileRepositoryProvider = Provider<VendorProfileRepository>(
  (ref) => VendorProfileRepository(),
);

class BusinessProfileNotifier extends Notifier<BusinessProfileState> {
  @override
  BusinessProfileState build() {
    return const BusinessProfileState();
  }

  void updateProfile(BusinessProfileState newState) {
    state = newState;
  }

  Future<bool> saveAndSyncProfile(BusinessProfileState newState) async {
    state = newState;
    return ref.read(vendorProfileRepositoryProvider).saveProfile(newState);
  }

  Future<VendorProfileSaveResult> saveAndSyncProfileDetailed(
    BusinessProfileState newState,
  ) async {
    state = newState;
    return ref
        .read(vendorProfileRepositoryProvider)
        .saveProfileDetailed(newState);
  }

  Future<void> syncCurrentToBackend() async {
    await ref.read(vendorProfileRepositoryProvider).saveProfile(state);
  }

  /// Loads locally persisted profile immediately with zero network wait.
  void loadLocalForCurrentManager({
    String? overrideUserId,
    String? overrideEmail,
  }) {
    final local = ref.read(vendorProfileRepositoryProvider).loadLocalProfile(
          overrideUserId: overrideUserId,
          overrideEmail: overrideEmail,
        );
    if (local != null) {
      state = local;
    }
  }

  /// Local-first load followed by non-blocking background remote refresh.
  Future<void> loadForCurrentManager() async {
    loadLocalForCurrentManager();
    unawaited(refreshFromRemoteInBackground());
  }

  Future<void> refreshFromRemoteInBackground() async {
    final expectedUserId = SupabaseService.currentUserId;
    if (expectedUserId == null) return;
    if (kDebugMode) {
      debugPrint('[PROFILE] Remote refresh scheduled');
    }
    final refreshed = await ref
        .read(vendorProfileRepositoryProvider)
        .refreshRemoteProfile(overrideUserId: expectedUserId);
    if (refreshed != null &&
        (SupabaseService.currentUserId == null ||
            SupabaseService.currentUserId == expectedUserId)) {
      state = refreshed;
    }
  }

  void reset() {
    state = const BusinessProfileState();
  }

  void setOperatingMode(BusinessOperatingMode mode) {
    state = state.copyWith(operatingMode: mode);
  }

  void patchPersonal({
    String? ownerName,
    String? email,
    String? phone,
    int? age,
    Gender? gender,
    String? preferredLanguage,
  }) {
    state = state.copyWith(
      ownerName: ownerName,
      email: email,
      phone: phone,
      age: age,
      gender: gender,
      preferredLanguage: preferredLanguage,
    );
  }
}

final businessProfileProvider =
    NotifierProvider<BusinessProfileNotifier, BusinessProfileState>(
      BusinessProfileNotifier.new,
    );
