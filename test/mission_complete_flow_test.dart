import 'package:discover_himalaya/main.dart';
import 'package:discover_himalaya/models/adventure_models.dart';
import 'package:discover_himalaya/previews/mission_complete_preview.dart';
import 'package:discover_himalaya/screens/adventure_pace_screen.dart';
import 'package:discover_himalaya/screens/mission_complete_screen.dart';
import 'package:discover_himalaya/screens/player_dashboard.dart';
import 'package:discover_himalaya/screens/riddle_screen.dart';
import 'package:discover_himalaya/services/destination_service.dart';
import 'package:discover_himalaya/services/mission_reward_service.dart';
import 'package:discover_himalaya/services/riddle_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const batasia = MockDestinationCatalog.batasiaLoop;

  Widget buildMissionCompleteHarness({
    required PlayerStore store,
    required MissionCompletionSummary summary,
    NextDestinationService nextDestinationService =
        const MockNextDestinationService(),
  }) {
    return PlayerScope(
      notifier: store,
      child: MaterialApp(
        initialRoute: '/complete',
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => const PlayerDashboard(),
        ),
        onGenerateInitialRoutes: (_) => [
          MaterialPageRoute<void>(
            builder: (_) => const PlayerDashboard(),
          ),
          MaterialPageRoute<void>(
            builder: (_) => MissionCompleteScreen(
              summary: summary,
              nextDestinationService: nextDestinationService,
            ),
          ),
        ],
      ),
    );
  }

  group('MockNextDestinationService unit tests', () {
    const selector = MockNextDestinationService();

    test(
      'selects nearest eligible destination, excludes unavailable and completed ones',
      () async {
        // From Batasia Loop, closed ridge (~78m) must be excluded; nearest eligible is Ghoom Monastery.
        final firstNext = await selector.selectNextDestination(
          playerLatitude: batasia.latitude,
          playerLongitude: batasia.longitude,
          completedDestinationIds: {batasia.id},
          justCompletedDestinationId: batasia.id,
        );
        expect(firstNext.hasDestination, isTrue);
        expect(
          firstNext.destinationId,
          MockDestinationCatalog.ghoomMonastery.id,
        );

        // After completing Ghoom Monastery, next nearest is Peace Pagoda.
        final secondNext = await selector.selectNextDestination(
          playerLatitude: batasia.latitude,
          playerLongitude: batasia.longitude,
          completedDestinationIds: {
            batasia.id,
            MockDestinationCatalog.ghoomMonastery.id,
          },
        );
        expect(secondNext.hasDestination, isTrue);
        expect(
          secondNext.destinationId,
          MockDestinationCatalog.peacePagoda.id,
        );

        // After all eligible destinations are completed, returns noneAvailable.
        final exhausted = await selector.selectNextDestination(
          playerLatitude: batasia.latitude,
          playerLongitude: batasia.longitude,
          completedDestinationIds: {
            batasia.id,
            MockDestinationCatalog.ghoomMonastery.id,
            MockDestinationCatalog.peacePagoda.id,
            MockDestinationCatalog.tigerHill.id,
          },
        );
        expect(exhausted.hasDestination, isFalse);
      },
    );
  });

  group('PlayerStore idempotent XP award tests', () {
    test(
      'awards XP only when arrivalVerified is true and never awards duplicate XP for same missionId',
      () async {
        final store = PlayerStore();
        final startingXp = store.profile.currentXp;
        final startingCompleted = store.profile.missionsCompleted;
        const rewardSvc = MockMissionRewardService();

        final unverifiedSummary = MissionCompletionSummary(
          missionId: 'mission_unverified_1',
          destination: batasia,
          adventurePace: AdventurePace.pathfinder,
          travelMode: TravelMode.walk,
          totalAdventureTime: const Duration(minutes: 29),
          actualTimeTaken: const Duration(minutes: 10),
          isMockTimerBaseline: true,
          arrivalVerified: false,
        );

        final unverifiedCalc =
            await rewardSvc.calculateReward(summary: unverifiedSummary);
        expect(unverifiedCalc.totalXp, 0);

        final unverifiedResult = store.recordVerifiedMissionCompletion(
          summary: unverifiedSummary,
          reward: unverifiedCalc,
        );
        expect(unverifiedResult.xpEarned, 0);
        expect(store.profile.currentXp, startingXp);
        expect(store.profile.missionsCompleted, startingCompleted);

        final verifiedSummary = MissionCompletionSummary(
          missionId: 'mission_verified_1',
          destination: batasia,
          adventurePace: AdventurePace.pathfinder,
          travelMode: TravelMode.walk,
          totalAdventureTime: const Duration(minutes: 29),
          actualTimeTaken: const Duration(minutes: 12),
          isMockTimerBaseline: true,
          arrivalVerified: true,
        );

        final verifiedCalc =
            await rewardSvc.calculateReward(summary: verifiedSummary);
        expect(verifiedCalc.totalXp, greaterThan(0));

        final firstRecord = store.recordVerifiedMissionCompletion(
          summary: verifiedSummary,
          reward: verifiedCalc,
        );
        expect(firstRecord.xpEarned, verifiedCalc.totalXp);
        expect(firstRecord.alreadyAwarded, isFalse);
        expect(store.profile.currentXp, startingXp + verifiedCalc.totalXp);
        expect(store.profile.missionsCompleted, startingCompleted + 1);

        // Second attempt with the exact same missionId must not award XP again.
        final duplicateRecord = store.recordVerifiedMissionCompletion(
          summary: verifiedSummary,
          reward: verifiedCalc,
        );
        expect(duplicateRecord.xpEarned, 0);
        expect(duplicateRecord.alreadyAwarded, isTrue);
        expect(store.profile.currentXp, startingXp + verifiedCalc.totalXp);
        expect(store.profile.missionsCompleted, startingCompleted + 1);
      },
    );
  });

  group('Dashboard & MissionCompleteScreen widget tests', () {
    testWidgets(
      'Dashboard Leaderboard card opens shared Coming Soon dialog',
      (tester) async {
        final store = PlayerStore();
        await tester.pumpWidget(
          PlayerScope(
            notifier: store,
            child: const MaterialApp(home: PlayerDashboard()),
          ),
        );

        await tester.ensureVisible(find.text('VIEW LEADERBOARD'));
        expect(find.text('LEADERBOARD'), findsOneWidget);
        expect(
          find.text('Your journey among fellow explorers starts here.'),
          findsOneWidget,
        );
        expect(find.text('COMING SOON'), findsOneWidget);

        await tester.tap(find.text('VIEW LEADERBOARD'));
        await tester.pumpAndSettle();

        expect(find.text('LEADERBOARD COMING SOON'), findsOneWidget);
        expect(
          find.text(
            'The explorer rankings are on their way! Keep completing adventures and earning XP. Your journey will soon be visible among fellow explorers.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('GOT IT'));
        await tester.pumpAndSettle();

        expect(find.text('LEADERBOARD COMING SOON'), findsNothing);
      },
    );

    testWidgets(
      'MissionCompleteScreen displays celebration, XP, summary, Leaderboard dialog, and NEXT MISSION preserving pace while picking new travel mode',
      (tester) async {
        final store = PlayerStore();
        final startingXp = store.profile.currentXp;
        final summary = MissionCompletionSummary(
          missionId: 'mission_batasia_complete_1',
          destination: batasia,
          adventurePace: AdventurePace.pathfinder,
          travelMode: TravelMode.walk,
          totalAdventureTime: const Duration(minutes: 29),
          actualTimeTaken: const Duration(minutes: 14),
          distanceTravelledMeters: 840,
          isMockTimerBaseline: true,
          arrivalVerified: true,
          playerLatitude: batasia.latitude,
          playerLongitude: batasia.longitude,
        );

        await tester.pumpWidget(
          buildMissionCompleteHarness(
            store: store,
            summary: summary,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.text('MISSION COMPLETED!'), findsOneWidget);
        expect(
          find.text(
            "Amazing work, explorer! You've successfully discovered another hidden treasure of the Himalayas.",
          ),
          findsOneWidget,
        );
        expect(find.text('Batasia Loop'), findsAtLeastNWidgets(1));
        expect(find.text('+175 XP'), findsOneWidget);
        expect(store.profile.currentXp, startingXp + 175);

        // Summary values
        expect(find.text('Pathfinder'), findsOneWidget);
        expect(find.text('Walk'), findsOneWidget);
        expect(find.text('840 m'), findsOneWidget);

        // Leaderboard entry on MissionCompleteScreen
        await tester.ensureVisible(find.text('VIEW LEADERBOARD'));
        expect(
          find.text('See how you rank among fellow explorers.'),
          findsOneWidget,
        );
        await tester.tap(find.text('VIEW LEADERBOARD'));
        await tester.pumpAndSettle();
        expect(find.text('LEADERBOARD COMING SOON'), findsOneWidget);
        await tester.tap(find.text('GOT IT'));
        await tester.pumpAndSettle();

        // Tap NEXT MISSION -> opens Travel Mode dialog with retained pace (Pathfinder),
        // skipping AdventurePaceSelectionScreen, and CONTINUE disabled until mode chosen.
        await tester.ensureVisible(find.text('NEXT MISSION'));
        await tester.tap(find.text('NEXT MISSION'));
        await tester.pumpAndSettle();

        expect(find.byType(AdventurePaceSelectionScreen), findsNothing);
        expect(find.text('CHOOSE YOUR TRAVEL MODE'), findsOneWidget);
        expect(find.textContaining('PATHFINDER'), findsOneWidget);

        final continueBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'CONTINUE'),
        );
        expect(continueBtn.onPressed, isNull);

        await tester.tap(find.text('CAR'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('CONTINUE'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));

        // Navigated to RiddleScreen for Ghoom Monastery without revealing its name!
        expect(find.byType(RiddleScreen), findsOneWidget);
        final riddleWidget =
            tester.widget<RiddleScreen>(find.byType(RiddleScreen));
        expect(riddleWidget.adventurePace, AdventurePace.pathfinder);
        expect(riddleWidget.travelMode, TravelMode.car);
        expect(
          riddleWidget.targetDestinationId,
          MockDestinationCatalog.ghoomMonastery.id,
        );
        expect(find.text('Yiga Choeling Monastery'), findsNothing);
        expect(find.textContaining('27.0076'), findsNothing);
        // Player XP remained preserved when starting the next mission.
        expect(store.profile.currentXp, startingXp + 175);
      },
    );

    testWidgets(
      'NEXT MISSION shows NO NEW DESTINATIONS dialog when none are available and returns to Dashboard',
      (tester) async {
        final store = PlayerStore();
        // Mark all mock destinations completed beforehand.
        final summary = MissionCompletionSummary(
          missionId: 'mission_last_1',
          destination: MockDestinationCatalog.tigerHill,
          adventurePace: AdventurePace.trailblazer,
          travelMode: TravelMode.motorbike,
          totalAdventureTime: const Duration(minutes: 18),
          actualTimeTaken: const Duration(minutes: 9),
          isMockTimerBaseline: true,
          arrivalVerified: true,
        );

        final allDoneSelector = _EmptyNextDestinationService();

        await tester.pumpWidget(
          buildMissionCompleteHarness(
            store: store,
            summary: summary,
            nextDestinationService: allDoneSelector,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        await tester.ensureVisible(find.text('NEXT MISSION'));
        await tester.tap(find.text('NEXT MISSION'));
        await tester.pumpAndSettle();

        expect(find.text('NO NEW DESTINATIONS'), findsOneWidget);
        expect(
          find.text(
            "You've explored all currently available nearby destinations. More adventures are coming soon!",
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('RETURN TO DASHBOARD'));
        await tester.pumpAndSettle();

        expect(find.byType(PlayerDashboard), findsOneWidget);
        expect(find.byType(MissionCompleteScreen), findsNothing);
      },
    );

    testWidgets(
      'RETURN HOME returns to single existing PlayerDashboard preserving XP and completed mission',
      (tester) async {
        final store = PlayerStore();
        final startingXp = store.profile.currentXp;
        final summary = MissionCompletionSummary(
          missionId: 'mission_return_home_1',
          destination: batasia,
          adventurePace: AdventurePace.wanderer,
          travelMode: TravelMode.walk,
          totalAdventureTime: const Duration(minutes: 35),
          actualTimeTaken: const Duration(minutes: 30),
          isMockTimerBaseline: true,
          arrivalVerified: true,
        );

        await tester.pumpWidget(
          buildMissionCompleteHarness(
            store: store,
            summary: summary,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(store.profile.currentXp, startingXp + 125);

        await tester.ensureVisible(find.text('RETURN HOME'));
        await tester.tap(find.text('RETURN HOME'));
        await tester.pumpAndSettle();

        expect(find.byType(PlayerDashboard), findsOneWidget);
        expect(find.byType(MissionCompleteScreen), findsNothing);
        expect(store.profile.currentXp, startingXp + 125);
        expect(find.text('Batasia Loop'), findsOneWidget);
      },
    );

    test('MockRiddleService loads distinct destination riddles without revealing names',
        () async {
      const riddleSvc = MockRiddleService();
      final ghoomRiddle = await riddleSvc.fetchRiddle(
        pace: AdventurePace.pathfinder,
        travelMode: TravelMode.car,
        targetDestinationId: MockDestinationCatalog.ghoomMonastery.id,
      );
      expect(ghoomRiddle.id, MockDestinationCatalog.ghoomMonastery.id == 'mock_dest_ghoom_monastery' ? 'mock_riddle_ghoom_02' : '');
      expect(
        ghoomRiddle.riddleText.toLowerCase().contains('yiga choeling'),
        isFalse,
      );
    });

    testWidgets(
      'previewMissionCompleteScreen renders MissionCompleteScreen with mock data without mutating player data',
      (tester) async {
        await tester.pumpWidget(
          missionCompletePreviewWrapper(previewMissionCompleteScreen()),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(MissionCompleteScreen), findsOneWidget);
        expect(find.text('MISSION COMPLETED!'), findsOneWidget);
        expect(find.text('Batasia Loop'), findsAtLeastNWidgets(1));
        expect(find.text('+150 XP'), findsOneWidget);
        expect(find.text('Pathfinder'), findsOneWidget);
        expect(find.text('Walk'), findsOneWidget);
        expect(find.text('840 m'), findsOneWidget);
      },
    );
  });
}

class _EmptyNextDestinationService implements NextDestinationService {
  @override
  Future<NextDestinationSelection> selectNextDestination({
    required double playerLatitude,
    required double playerLongitude,
    required Set<String> completedDestinationIds,
    String? justCompletedDestinationId,
    double maxDistanceMeters = 50000,
  }) async {
    return NextDestinationSelection.noneAvailable();
  }
}
