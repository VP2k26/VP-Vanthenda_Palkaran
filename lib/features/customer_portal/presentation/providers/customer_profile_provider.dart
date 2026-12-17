import 'package:flutter_riverpod/flutter_riverpod.dart';

enum CustomerGender { female, male }

class CustomerProfileState {
  final String fullName;
  final String phone;
  final String email;
  final String address;
  final String gateNote;
  final CustomerGender gender;

  const CustomerProfileState({
    this.fullName = 'Sundar Rajan',
    this.phone = '+91 98401 98765',
    this.email = 'sundar@gmail.com',
    this.address = '12/4, North Car Street, Triplicane, Chennai 600005',
    this.gateNote =
        'Leave bottles in the wire basket hanging outside the grill gate',
    this.gender = CustomerGender.male,
  });

  bool get isFemale => gender == CustomerGender.female;

  String get profileSvgAsset => isFemale
      ? 'assets/svg_file/women profile.svg'
      : 'assets/svg_file/mens profile.svg';

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Customer';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  CustomerProfileState copyWith({
    String? fullName,
    String? phone,
    String? email,
    String? address,
    String? gateNote,
    CustomerGender? gender,
  }) {
    return CustomerProfileState(
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      gateNote: gateNote ?? this.gateNote,
      gender: gender ?? this.gender,
    );
  }
}

class CustomerProfileNotifier extends Notifier<CustomerProfileState> {
  @override
  CustomerProfileState build() => const CustomerProfileState();

  void updateProfile({
    required String fullName,
    required String phone,
    required String email,
    required String address,
    required String gateNote,
    CustomerGender? gender,
  }) {
    state = CustomerProfileState(
      fullName: fullName.trim().isEmpty ? 'Customer' : fullName.trim(),
      phone: phone.trim(),
      email: email.trim(),
      address: address.trim(),
      gateNote: gateNote.trim(),
      gender: gender ?? state.gender,
    );
  }

  void setGender(CustomerGender gender) {
    state = state.copyWith(gender: gender);
  }
}

final customerProfileProvider =
    NotifierProvider<CustomerProfileNotifier, CustomerProfileState>(
      CustomerProfileNotifier.new,
    );
