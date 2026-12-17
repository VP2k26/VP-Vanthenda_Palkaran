import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/auth/user_role.dart';
import '../../../../core/database/supabase_service.dart';
import '../../../../core/validators/email_validator.dart';
import '../../../../core/validators/mobile_validator.dart';

class AuthRepository {
  GoTrueClient get _auth => SupabaseService.auth;

  /// Sign in with email and password.
  Future<void> signInWithEmail(String email, String password) async {
    final normalizedEmail =
        AppEmailValidator.validate(email).normalizedValue ?? email.trim();
    await _auth.signInWithPassword(email: normalizedEmail, password: password);
  }

  /// Send OTP to phone
  Future<void> signInWithPhone(String phone) async {
    final normalizedPhone =
        AppMobileValidator.normalizeToE164(phone) ?? phone.trim();
    await _auth.signInWithOtp(phone: normalizedPhone);
  }

  /// Verify OTP
  Future<void> verifyOtp(String phone, String otp) async {
    final normalizedPhone =
        AppMobileValidator.normalizeToE164(phone) ?? phone.trim();
    await _auth.verifyOTP(
      phone: normalizedPhone,
      token: otp,
      type: OtpType.sms,
    );
  }

  /// Sign up with email, password, and user profile metadata (username, phone, role).
  Future<void> signUp(
    String email,
    String password, {
    String? username,
    String? phone,
    String? role,
  }) async {
    final normalizedEmail =
        AppEmailValidator.validate(email).normalizedValue ?? email.trim();
    final normalizedPhone = (phone != null && phone.trim().isNotEmpty)
        ? (AppMobileValidator.normalizeToE164(phone) ?? phone.trim())
        : null;
    await _auth.signUp(
      email: normalizedEmail,
      password: password,
      data: {
        if (username != null && username.trim().isNotEmpty)
          'username': username.trim(),
        if (normalizedPhone != null && normalizedPhone.isNotEmpty)
          'phone': normalizedPhone,
        if (role != null && role.isNotEmpty) 'role': role,
      },
    );
  }

  /// Sign out the current user.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Resend signup verification email.
  Future<void> resendVerificationEmail(String email) async {
    final normalizedEmail =
        AppEmailValidator.validate(email).normalizedValue ?? email.trim();
    await _auth.resend(type: OtpType.signup, email: normalizedEmail);
  }

  /// Send password reset email.
  Future<void> resetPasswordForEmail(String email) async {
    final normalizedEmail =
        AppEmailValidator.validate(email).normalizedValue ?? email.trim();
    await _auth.resetPasswordForEmail(normalizedEmail);
  }

  /// Update password for the currently authenticated user.
  Future<void> updatePassword(String newPassword) async {
    await _auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Refresh the current session to verify token validity (bounded timeout).
  Future<void> refreshSession() async {
    await _auth.refreshSession().timeout(const Duration(seconds: 4));
  }

  /// Returns true if a locally persisted session/user currently exists.
  bool get isAuthenticated =>
      SupabaseService.isInitialized && _auth.currentUser != null;

  /// Returns true if the current access token is expired locally.
  bool get isAccessTokenExpired =>
      SupabaseService.isInitialized && (_auth.currentSession?.isExpired ?? false);

  /// Returns the current user's ID or null.
  String? get currentUserId =>
      SupabaseService.isInitialized ? _auth.currentUser?.id : null;

  /// Returns the current user's email or null.
  String? get currentUserEmail =>
      SupabaseService.isInitialized ? _auth.currentUser?.email : null;

  /// Detects the authenticated user's role.
  Future<UserRole> getUserRole() => SupabaseService.getUserRole();

  /// Stream of auth state changes.
  Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;
}
