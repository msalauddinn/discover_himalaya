import 'package:discover_himalaya/main.dart';
import 'package:discover_himalaya/models/adventure_models.dart';
import 'package:discover_himalaya/screens/adventure_pace_screen.dart';
import 'package:discover_himalaya/screens/destination_placeholder_screen.dart';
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

      // Tap START ADVENTURE on PlayerDashboard.
      await tester.ensureVisible(find.text('START ADVENTURE'));
      await tester.tap(find.text('START ADVENTURE'));
      await tester.pumpAndSettle();

      expect(find.byType(AdventurePaceSelectionScreen), findsOneWidget);
      expect(find.text('WANDERER'), findsOneWidget);
      expect(find.text('PATHFINDER'), findsOneWidget);
      expect(find.text('TRAILBLAZER'), findsOneWidget);

      // Select Pathfinder pace -> opens Travel Mode dialog.
      await tester.tap(find.text('PATHFINDER'));
      await tester.pumpAndSettle();

      expect(find.text('CHOOSE YOUR TRAVEL MODE'), findsOneWidget);
      expect(find.text('How will you explore the Himalayas?'), findsOneWidget);
      expect(find.text('WALK'), findsOneWidget);
      expect(find.text('CAR'), findsOneWidget);
      expect(find.text('MOTORBIKE'), findsOneWidget);

      // CONTINUE is disabled initially.
      final continueBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'CONTINUE'),
      );
      expect(continueBtn.onPressed, isNull);

      // Select MOTORBIKE -> CONTINUE becomes enabled -> navigates to RiddleScreen.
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
    'RiddleScreen keeps timer and hints across wrong answers and auto-navigates on solve',
    (tester) async {
      final timerController = AdventureTimerController();
      addTearDown(timerController.dispose);

      await tester.pumpWidget(
        buildTestApp(
          RiddleScreen(
            adventurePace: AdventurePace.wanderer,
            travelMode: TravelMode.walk,
            timerController: timerController,
          ),
        ),
      );

      // Wait for mock riddle fetch (250ms).
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('TIME REMAINING'), findsOneWidget);
      expect(find.text('YOUR TOTAL ADVENTURE TIME'), findsOneWidget);
      expect(find.text('Solving the riddle'), findsOneWidget);
      expect(
        find.text('Travelling to the destination and verifying your arrival'),
        findsOneWidget,
      );
      expect(find.text('Manage your time wisely, explorer!'), findsOneWidget);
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
      expect(
        find.text("That's not the right answer. Don't give up, explorer!"),
        findsOneWidget,
      );

      // Tap TRY AGAIN -> hints remain used (2 remaining) and timer still runs.
      await tester.tap(find.text('TRY AGAIN'));
      await tester.pump();
      expect(find.text('NOT QUITE!'), findsNothing);
      expect(find.text('2 HINTS REMAINING'), findsOneWidget);
      expect(timerController.isRunning, isTrue);

      // Submit the mock correct answer.
      await tester.enterText(find.byType(TextField), 'Batasia Loop');
      await tester.ensureVisible(find.text('SUBMIT ANSWER'));
      await tester.tap(find.text('SUBMIT ANSWER'));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('MYSTERY SOLVED!'), findsOneWidget);
      expect(
        find.text("Excellent work, explorer. You've uncovered the secret!"),
        findsOneWidget,
      );

      // Wait ~1.5s for automatic transition to DestinationPlaceholderScreen.
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();

      expect(find.byType(DestinationPlaceholderScreen), findsOneWidget);
      expect(find.text('DESTINATION REVEALED'), findsOneWidget);
    },
  );
}
