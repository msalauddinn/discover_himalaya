import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/adventure_models.dart';
import '../screens/mission_complete_screen.dart';
import '../services/destination_service.dart';
import '../services/mission_reward_service.dart';

// ============================================================================
// PREVIEW-ONLY DATA & ISOLATED DEPENDENCIES (never used in production flows)
// ============================================================================

const DestinationData _previewDestination = DestinationData(
  id: 'preview_dest_batasia_loop',
  name: 'Batasia Loop',
  region: 'Darjeeling, West Bengal',
  description:
      'Preview-only landmark entry for rendering MissionCompleteScreen.',
  imageUrls: [],
  latitude: 27.0169,
  longitude: 88.2484,
  isMockData: true,
);

const MissionCompletionSummary _previewMissionSummary =
    MissionCompletionSummary(
  missionId: 'preview_mission_001',
  destination: _previewDestination,
  adventurePace: AdventurePace.pathfinder,
  travelMode: TravelMode.walk,
  totalAdventureTime: Duration(minutes: 29),
  actualTimeTaken: Duration(minutes: 14, seconds: 25),
  distanceTravelledMeters: 840,
  isMockTimerBaseline: true,
  arrivalVerified: true,
  playerLatitude: 27.0169,
  playerLongitude: 88.2484,
);

/// Pre-computed mock reward passed straight to [MissionCompleteScreen] so the
/// preview displays `+150 XP` without triggering [PlayerStore] XP mutations or
/// GPS arrival checks.
const MissionRewardResult _previewRewardResult = MissionRewardResult(
  xpEarned: 150,
  previousXp: 180,
  newTotalXp: 330,
  nextLevelXp: 500,
  previousLevel: 1,
  newLevel: 1,
  newTitle: 'EXPLORER',
  didLevelUp: false,
  alreadyAwarded: false,
  isMockReward: true,
);

/// No-op reward service for preview isolation.
class _PreviewMissionRewardService implements MissionRewardService {
  const _PreviewMissionRewardService();

  @override
  Future<MissionRewardCalculation> calculateReward({
    required MissionCompletionSummary summary,
  }) async {
    return const MissionRewardCalculation(
      baseXp: 100,
      paceBonusXp: 50,
      timeBonusXp: 0,
      totalXp: 150,
      isMockReward: true,
    );
  }
}

/// Preview-safe destination selector that never reads or mutates production state.
class _PreviewNextDestinationService implements NextDestinationService {
  const _PreviewNextDestinationService();

  @override
  Future<NextDestinationSelection> selectNextDestination({
    required double playerLatitude,
    required double playerLongitude,
    required Set<String> completedDestinationIds,
    String? justCompletedDestinationId,
    double maxDistanceMeters = 50000,
  }) async {
    return NextDestinationSelection.noneAvailable(isMockData: true);
  }
}

/// Wraps the previewed widget with an isolated in-memory [PlayerStore] (never
/// persisted or initialized from disk) and Discover Himalaya's Material 3 theme.
Widget missionCompletePreviewWrapper(Widget child) {
  final previewStore = PlayerStore();
  return PlayerScope(
    notifier: previewStore,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: DiscoverHimalayaApp.buildAppTheme(),
      darkTheme: DiscoverHimalayaApp.buildAppTheme(),
      home: child,
    ),
  );
}

/// Flutter Widget Preview for [MissionCompleteScreen] using isolated mock data.
@Preview(
  group: 'Mission Complete',
  name: 'Mission Complete Screen (Mock)',
  size: Size(412, 915),
  brightness: Brightness.dark,
  wrapper: missionCompletePreviewWrapper,
)
Widget previewMissionCompleteScreen() {
  return const MissionCompleteScreen(
    summary: _previewMissionSummary,
    initialRewardResult: _previewRewardResult,
    rewardService: _PreviewMissionRewardService(),
    nextDestinationService: _PreviewNextDestinationService(),
  );
}
