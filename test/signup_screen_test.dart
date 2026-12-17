import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/screens/signup_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      'SignupScreen renders selected & unselected customer splash PNGs without error',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SignupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Default role is 'customer' -> selected PNG asset should be rendered
    final selectedImages = tester
        .widgetList<Image>(find.byType(Image))
        .where(
          (img) =>
              img.image is AssetImage &&
              (img.image as AssetImage).assetName ==
                  'assets/images/customer_splash_selected.png',
        )
        .toList();
    expect(selectedImages.length, 1);

    // Switch to 'Manager' -> Customer should switch to unselected PNG asset
    await tester.tap(find.text('Manager'));
    await tester.pumpAndSettle();

    final unselectedImages = tester
        .widgetList<Image>(find.byType(Image))
        .where(
          (img) =>
              img.image is AssetImage &&
              (img.image as AssetImage).assetName ==
                  'assets/images/customer_splash_unselected.png',
        )
        .toList();
    expect(unselectedImages.length, 1);
    expect(tester.takeException(), isNull);
  });
}
