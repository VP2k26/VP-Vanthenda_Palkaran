import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanthenda_paalkaran/core/localization/app_localizations.dart';
import 'package:vanthenda_paalkaran/core/validators/email_typo_banner.dart';
import 'package:vanthenda_paalkaran/core/validators/email_typo_detector.dart';
import 'package:vanthenda_paalkaran/core/validators/email_validator.dart';
import 'package:vanthenda_paalkaran/core/validators/input_normalizer.dart';
import 'package:vanthenda_paalkaran/core/validators/mobile_validator.dart';
import 'package:vanthenda_paalkaran/core/validators/password_strength_line.dart';
import 'package:vanthenda_paalkaran/core/validators/password_validator.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/screens/signup_screen.dart';

void main() {
  group('AppEmailValidator', () {
    test('rejects empty required email and allows empty optional email', () {
      final req = AppEmailValidator.validate('   ');
      expect(req.isValid, isFalse);
      expect(req.errorKey, 'val_email_required');

      final opt = AppEmailValidator.validate('  ', isRequired: false);
      expect(opt.isValid, isTrue);
      expect(opt.normalizedValue, '');
    });

    test('rejects invalid email formats', () {
      const invalidCases = [
        'srimaan',
        'srimaan@',
        '@gmail.com',
        'srimaan@gmail',
        'srimaan@@gmail.com',
        'srimaan..test@gmail.com',
        'srimaan test@gmail.com',
        'srimaan@.gmail.com',
        'srimaan@gmail.com.',
      ];

      for (final raw in invalidCases) {
        final res = AppEmailValidator.validate(raw);
        expect(res.isValid, isFalse, reason: 'Expected "$raw" to be invalid');
      }
    });

    test('accepts valid standard, alias, and custom business domains', () {
      const validCases = [
        'user@example.com',
        'user.name@example.com',
        'user+vendor@example.com',
        'admin@company.co.in',
        'dairy.ops@farmfresh.io',
      ];

      for (final raw in validCases) {
        final res = AppEmailValidator.validate(raw);
        expect(res.isValid, isTrue, reason: 'Expected "$raw" to be valid');
        expect(res.suggestedValue, isNull);
      }
    });

    test('trims whitespace and normalizes domain to lowercase', () {
      final res = AppEmailValidator.validate('  Sundar.Rajan+Milk@GMAIL.COM  ');
      expect(res.isValid, isTrue);
      expect(res.normalizedValue, 'Sundar.Rajan+Milk@gmail.com');
    });
  });

  group('EmailTypoDetector & EmailTypoTracker', () {
    test('detects common public domain typos conservatively', () {
      const cases = {
        'srimaan@gmail.co': 'srimaan@gmail.com',
        'srimaan@gmial.com': 'srimaan@gmail.com',
        'srimaan@gamil.com': 'srimaan@gmail.com',
        'srimaan@gmail.con': 'srimaan@gmail.com',
        'srimaan@gmaill.com': 'srimaan@gmail.com',
        'srimaan@yahoo.con': 'srimaan@yahoo.com',
        'srimaan@outlok.com': 'srimaan@outlook.com',
        'srimaan@hotmial.com': 'srimaan@hotmail.com',
      };

      cases.forEach((input, expected) {
        final res = AppEmailValidator.validate(input);
        expect(res.isValid, isTrue);
        expect(res.suggestedValue, expected);
      });
    });

    test('does not suggest corrections for uncommon custom business domains', () {
      expect(EmailTypoDetector.suggest('owner@paalkaran.in'), isNull);
      expect(EmailTypoDetector.suggest('ops@mycustomdairy.co'), isNull);
    });

    test('tracks dismissal per address and resets when email changes', () {
      final tracker = EmailTypoTracker();

      expect(tracker.evaluate('user@gmial.com'), 'user@gmail.com');
      expect(tracker.hasUnacknowledgedSuggestion, isTrue);

      tracker.dismissCurrent('user@gmial.com');
      expect(tracker.hasUnacknowledgedSuggestion, isFalse);
      // Same unchanged address stays dismissed
      expect(tracker.evaluate('USER@GMIAL.COM'), isNull);
      expect(tracker.evaluate('user@gmial.com'), isNull);

      // Different typo resets dismissal state
      expect(tracker.evaluate('user@gamil.com'), 'user@gmail.com');
      expect(tracker.hasUnacknowledgedSuggestion, isTrue);
    });
  });

  group('AppMobileValidator', () {
    test('rejects empty required mobile and allows optional empty', () {
      final req = AppMobileValidator.validate('');
      expect(req.isValid, isFalse);
      expect(req.errorKey, 'val_mobile_required');

      final opt = AppMobileValidator.validate('', isRequired: false);
      expect(opt.isValid, isTrue);
      expect(opt.normalizedValue, '');
    });

    test('normalizes valid 10-digit Indian and pasted +91 numbers to E.164', () {
      const inputs = [
        '9876543210',
        '+919876543210',
        '+91 98765 43210',
        '+91-98765-43210',
        '09876543210',
      ];
      for (final raw in inputs) {
        final res = AppMobileValidator.validate(raw);
        expect(res.isValid, isTrue, reason: 'Expected "$raw" to be valid');
        expect(res.normalizedValue, '+919876543210');
      }
    });

    test('supports valid international mobile numbers', () {
      final res = AppMobileValidator.validate('+1 415 555 2671', requireMobileType: false);
      expect(res.isValid, isTrue);
      expect(res.normalizedValue, '+14155552671');
    });

    test('rejects alphabetic, incomplete, excessive, duplicate country code, and invalid prefix numbers', () {
      expect(AppMobileValidator.validate('98765abc10').isValid, isFalse);
      expect(AppMobileValidator.validate('98765').errorKey, 'val_mobile_incomplete');
      expect(AppMobileValidator.validate('+919876543210123').isValid, isFalse);
      expect(AppMobileValidator.validate('919876543210').isValid, isFalse);
      expect(AppMobileValidator.validate('+91919876543210').isValid, isFalse);
      expect(AppMobileValidator.validate('+09876543210').isValid, isFalse);
      expect(AppMobileValidator.validate('1234567890').isValid, isFalse);
    });

    test('rejects Indian landline numbers when mobile type is required', () {
      final landline = AppMobileValidator.validate('+91 44 2233 4455');
      expect(landline.isValid, isFalse);
      expect(landline.errorKey, 'val_mobile_landline_not_allowed');
    });
  });

  group('InputNormalizer & Localization', () {
    test('masks email addresses safely for verification screen', () {
      expect(InputNormalizer.maskEmail('srimaan@gmail.com'), 'sr***n@gmail.com');
      expect(InputNormalizer.maskEmail('ab@gmail.com'), 'a*@gmail.com');
      expect(InputNormalizer.maskEmail('a@gmail.com'), '*@gmail.com');
    });

    test('provides English and Tamil translations for all validation keys', () {
      const keys = [
        'val_email_required',
        'val_email_invalid',
        'val_email_whitespace',
        'val_email_consecutive_dots',
        'val_email_did_you_mean',
        'val_email_use_suggested',
        'val_email_keep_original',
        'val_email_confirm_suggestion',
        'val_mobile_required',
        'val_mobile_invalid_indian',
        'val_mobile_invalid_country',
        'val_mobile_invalid_chars',
        'val_mobile_landline_not_allowed',
        'val_mobile_incomplete',
        'val_mobile_too_long',
        'val_mobile_invalid',
        'auth_verify_title',
        'auth_verify_subtitle',
        'auth_verify_change_email',
        'auth_verify_return_login',
      ];

      for (final key in keys) {
        final en = AppLocalizations.tr('en', key);
        final ta = AppLocalizations.tr('ta', key);
        expect(en, isNot(equals(key)), reason: 'Missing en key: $key');
        expect(ta, isNot(equals(key)), reason: 'Missing ta key: $key');
        expect(en.trim(), isNotEmpty);
        expect(ta.trim(), isNotEmpty);
      }
    });
  });

  group('Widget tests for EmailTypoSuggestionBanner & SignupScreen', () {
    testWidgets('EmailTypoSuggestionBanner triggers Use suggested email and Keep original', (tester) async {
      var used = false;
      var kept = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmailTypoSuggestionBanner(
              suggestedEmail: 'srimaan@gmail.com',
              languageCode: 'en',
              requiresAcknowledgement: true,
              onUseSuggested: () => used = true,
              onKeepOriginal: () => kept = true,
            ),
          ),
        ),
      );

      expect(find.textContaining('srimaan@gmail.com?'), findsOneWidget);
      await tester.tap(find.text('Use suggested email'));
      expect(used, isTrue);

      await tester.tap(find.text('Keep original'));
      expect(kept, isTrue);
    });

    testWidgets('SignupScreen shows typo suggestion and blocks submission until acknowledged', (tester) async {
      tester.view.physicalSize = const Size(1280, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SignupScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Customer role so manager business setup isn't required
      await tester.tap(find.text('Customer'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(4));

      await tester.enterText(fields.at(0), 'Sundar');
      await tester.enterText(fields.at(1), '9876543210');
      await tester.enterText(fields.at(2), 'sundar@gmial.com');
      await tester.enterText(fields.at(3), 'Secret@123');
      await tester.pumpAndSettle();

      // Suggestion banner should appear automatically
      expect(find.textContaining('sundar@gmail.com?'), findsOneWidget);
      expect(find.text('Use suggested email'), findsOneWidget);
      expect(find.text('Keep original'), findsOneWidget);

      // Check terms and attempt submission before acknowledging suggestion
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      final signUpBtn = find.text('SIGN UP');
      await tester.ensureVisible(signUpBtn);
      await tester.tap(signUpBtn);
      await tester.pumpAndSettle();

      // Should block submission and highlight acknowledgement requirement
      expect(
        find.text(
          'Please confirm or dismiss the suggested email address before continuing.',
        ),
        findsOneWidget,
      );

      // Accept suggestion
      final useSuggested = find.text('Use suggested email');
      await tester.ensureVisible(useSuggested);
      await tester.tap(useSuggested);
      await tester.pumpAndSettle();

      // Banner disappears and email field now holds suggested value
      expect(find.text('Use suggested email'), findsNothing);
      expect(find.text('sundar@gmail.com'), findsOneWidget);

      // Drain pre-existing SignupScreen role-selector test-font overflow if any
      while (tester.takeException() != null) {}
    });
  });

  group('AppPasswordValidator & PasswordStrengthLine', () {
    test('enforces 6+ chars, 1 uppercase, 1 number, and only @#\$! special chars', () {
      expect(AppPasswordValidator.validate('').errorKey, 'val_pwd_required');
      expect(AppPasswordValidator.validate('Ab1@').errorKey, 'val_pwd_min_length');
      expect(AppPasswordValidator.validate('abcdef1@').errorKey, 'val_pwd_uppercase');
      expect(AppPasswordValidator.validate('Abcdef@').errorKey, 'val_pwd_number');
      expect(AppPasswordValidator.validate('Abcdef1').errorKey, 'val_pwd_special');
      expect(AppPasswordValidator.validate('Abc1%23').errorKey, 'val_pwd_disallowed_chars');
      expect(AppPasswordValidator.validate('Abc 1@2').errorKey, 'val_pwd_disallowed_chars');

      for (final valid in ['Milk@1', 'Dairy#2026', 'Paal\$99', 'Vend!1']) {
        final res = AppPasswordValidator.validate(valid);
        expect(res.isValid, isTrue, reason: 'Expected $valid to be valid');
        expect(res.strength, PasswordStrength.strong);
      }

      expect(
        AppPasswordValidator.validate('Abcdef1').strength,
        PasswordStrength.medium,
      );
      expect(
        AppPasswordValidator.validate('abc').strength,
        PasswordStrength.weak,
      );
    });

    testWidgets('PasswordStrengthLine renders Weak, Medium, Strong states', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                PasswordStrengthLine(password: 'abc', languageCode: 'en'),
                PasswordStrengthLine(password: 'Abcdef1', languageCode: 'en'),
                PasswordStrengthLine(password: 'Milk@1', languageCode: 'en'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Weak'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Strong'), findsOneWidget);
    });
  });
}
