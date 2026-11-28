import 'package:discover_himalaya/main.dart';
import 'package:discover_himalaya/models/adventure_models.dart';
import 'package:discover_himalaya/screens/adventure_pace_screen.dart';
import 'package:discover_himalaya/screens/destination_discovery_screen.dart';
import 'package:discover_himalaya/screens/player_dashboard.dart';
import 'package:discover_himalaya/screens/riddle_screen.dart';
import 'package:discover_himalaya/services/adventure_timer_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildTestApp(Widget home) {
    final store = PlayerStore();
    return PlayerScope(
      notifier: store,
      child: MaterialApp(home: home),
    );
  }

  testWidgets(
    'Pace selection opens Travel Mode dialog with disabled CONTINUE until chosen',
    (tester) async {
      await tester.pumpWidget(buildTestApp(const PlayerDashboard()));

      await tester.ensureVisible(find.text('START ADVENTURE'));
      await tester.tap(find.text('START ADVENTURE'));
      await tester.pumpAndSettle();

      expect(find.byType(AdventurePaceSelectionScreen), findsOneWidget);
      expect(find.text('WANDERER'), findsOneWidget);
      expect(find.text('PATHFINDER'), findsOneWidget);
      expect(find.text('TRAILBLAZER'), findsOneWidget);

      await tester.tap(find.text('PATHFINDER'));
      await tester.pumpAndSettle();

      expect(find.text('CHOOSE YOUR TRAVEL MODE'), findsOneWidget);
      expect(find.text('How will you explore the Himalayas?'), findsOneWidget);
      expect(find.text('WALK'), findsOneWidget);
      expect(find.text('CAR'), findsOneWidget);
      expect(find.text('MOTORBIKE'), findsOneWidget);

      final continueBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'CONTINUE'),
      );
      expect(continueBtn.onPressed, isNull);

      await tester.tap(find.text('MOTORBIKE'));
      await tester.pumpAndSettle();

      final enabledContinueBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'CONTINUE'),
      );
      expect(enabledContinueBtn.onPressed, isNotNull);

      await tester.tap(find.text('CONTINUE'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(RiddleScreen), findsOneWidget);
      final riddleWidget =
          tester.widget<RiddleScreen>(find.byType(RiddleScreen));
      expect(riddleWidget.adventurePace, AdventurePace.pathfinder);
      expect(riddleWidget.travelMode, TravelMode.motorbike);
    },
  );

  testWidgets(
    'RiddleScreen solves into DestinationDiscoveryScreen with gallery and single-dashboard Return Home',
    (tester) async {
      final timerController = AdventureTimerController();
      addTearDown(timerController.dispose);

      // Start from PlayerDashboard so Return Home can pop back to the existing root Dashboard.
      await tester.pumpWidget(buildTestApp(const PlayerDashboard()));

      await tester.ensureVisible(find.text('START ADVENTURE'));
      await tester.tap(find.text('START ADVENTURE'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('WANDERER'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('WALK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('CONTINUE'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(RiddleScreen), findsOneWidget);

      expect(find.text('TIME REMAINING'), findsOneWidget);
      expect(find.text('YOUR TOTAL ADVENTURE TIME'), findsOneWidget);
      expect(find.text('THE MYSTERY AWAITS'), findsOneWidget);
      expect(find.text('3 HINTS REMAINING'), findsOneWidget);

      // Reveal first hint.
      await tester.ensureVisible(find.text('REVEAL HINT'));
      await tester.tap(find.text('REVEAL HINT'));
      await tester.pump(const Duration(milliseconds: 550));

      expect(find.text('2 HINTS REMAINING'), findsOneWidget);
      expect(find.text('HINT 1'), findsOneWidget);

      // Submit an incorrect answer.
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Tiger Hill');
      await tester.ensureVisible(find.text('SUBMIT ANSWER'));
      await tester.tap(find.text('SUBMIT ANSWER'));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('NOT QUITE!'), findsOneWidget);
      await tester.tap(find.text('TRY AGAIN'));
      await tester.pump();
      expect(find.text('2 HINTS REMAINING'), findsOneWidget);

      // Submit the mock correct answer.
      await tester.enterText(find.byType(TextField), 'Batasia Loop');
      await tester.ensureVisible(find.text('SUBMIT ANSWER'));
      await tester.tap(find.text('SUBMIT ANSWER'));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('MYSTERY SOLVED!'), findsOneWidget);

      // Auto-dismiss after ~1.5s and navigate directly to DestinationDiscoveryScreen.
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();

      expect(find.byType(DestinationDiscoveryScreen), findsOneWidget);
      expect(find.text('DESTINATION DISCOVERED'), findsOneWidget);
      expect(find.text('Batasia Loop'), findsAtLeastNWidgets(1));
      expect(find.text('1 / 3'), findsOneWidget);

      // Swipe carousel to second photo.
      await tester.ensureVisible(find.byType(PageView));
      await tester.drag(find.byType(PageView), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);

      // Tap RETURN HOME -> confirmation dialog appears.
      await tester.ensureVisible(find.text('RETURN HOME'));
      await tester.tap(find.text('RETURN HOME'));
      await tester.pumpAndSettle();

      expect(find.text('LEAVE ADVENTURE?'), findsOneWidget);
      expect(
        find.text(
          'Are you sure you want to return home? Your current adventure progress may be lost.',
        ),
        findsOneWidget,
      );

      // STAY HERE keeps player on DestinationDiscoveryScreen.
      await tester.tap(find.text('STAY HERE'));
      await tester.pumpAndSettle();
      expect(find.byType(DestinationDiscoveryScreen), findsOneWidget);

      // Top app bar Home icon -> RETURN HOME pops back to single existing PlayerDashboard.
      await tester.tap(find.byTooltip('Return Home'));
      await tester.pumpAndSettle();
      expect(find.text('LEAVE ADVENTURE?'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'RETURN HOME'));
      await tester.pumpAndSettle();

      expect(find.byType(PlayerDashboard), findsOneWidget);
      expect(find.byType(DestinationDiscoveryScreen), findsNothing);
    },
  );
}
