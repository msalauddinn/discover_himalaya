import 'package:discover_himalaya/main.dart';
import 'package:discover_himalaya/screens/onboarding_screen.dart';
import 'package:discover_himalaya/screens/splash_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> verifySplashAtSize(
    WidgetTester tester, {
    required Size logicalSize,
    double textScale = 1.0,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = logicalSize;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: logicalSize,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: DiscoverHimalayaApp.buildAppTheme(),
          home: const SplashScreen(),
        ),
      ),
    );

    // First frame immediately shows the emblem without crashing or overflowing.
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Advance to 1.2s (well before the 2.0s navigation timer) and verify all
    // text elements are at full opacity and inside viewport bounds.
    await tester.pump(const Duration(milliseconds: 1200));
    expect(tester.takeException(), isNull);

    final discoverText = find.text('DISCOVER');
    final himalayaText = find.text('HIMALAYA');
    final taglineText = find.text('EXPLORE  ·  SOLVE  ·  DISCOVER');
    final footerText = find.text('DARJEELING · NORTH BENGAL');

    expect(discoverText, findsOneWidget);
    expect(himalayaText, findsOneWidget);
    expect(taglineText, findsOneWidget);
    expect(footerText, findsOneWidget);

    // Verify FadeTransition ancestor for tagline and footer reached full 1.0 opacity.
    final taglineFade = tester.widget<FadeTransition>(
      find.ancestor(of: taglineText, matching: find.byType(FadeTransition)).first,
    );
    final footerFade = tester.widget<FadeTransition>(
      find.ancestor(of: footerText, matching: find.byType(FadeTransition)).first,
    );
    expect(taglineFade.opacity.value, 1.0);
    expect(footerFade.opacity.value, 1.0);

    // Verify all text bounding boxes sit completely inside the screen bounds.
    for (final finder in [discoverText, himalayaText, taglineText, footerText]) {
      final rect = tester.getRect(finder);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(logicalSize.width));
      expect(rect.bottom, lessThanOrEqualTo(logicalSize.height));
      expect(rect.width, greaterThan(0));
      expect(rect.height, greaterThan(0));
    }

    // Advance past 2.0s + 550ms route transition and confirm OnboardingScreen loads.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(OnboardingScreen), findsOneWidget);
  }

  testWidgets('SplashScreen renders cleanly on compact 320x568 phone', (tester) async {
    await verifySplashAtSize(tester, logicalSize: const Size(320, 568));
  });

  testWidgets('SplashScreen renders cleanly on standard 412x915 phone', (tester) async {
    await verifySplashAtSize(tester, logicalSize: const Size(412, 915));
  });

  testWidgets('SplashScreen renders cleanly on large 800x1280 tablet', (tester) async {
    await verifySplashAtSize(tester, logicalSize: const Size(800, 1280));
  });

  testWidgets('SplashScreen renders cleanly with 1.4x accessibility text scale',
      (tester) async {
    await verifySplashAtSize(
      tester,
      logicalSize: const Size(360, 640),
      textScale: 1.4,
    );
  });
}
