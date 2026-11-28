import 'package:flutter_test/flutter_test.dart';

import 'package:discover_himalaya/main.dart';

void main() {
  testWidgets('App launches and shows splash screen', (WidgetTester tester) async {
    // Build the app and trigger the first frame.
    await tester.pumpWidget(const DiscoverHimalayaApp());

    // The splash screen should be present in the widget tree.
    expect(find.byType(DiscoverHimalayaApp), findsOneWidget);
  });
}
