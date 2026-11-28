import '../models/adventure_models.dart';

/// Contract for calculating XP rewards after verified mission arrival.
///
/// Future Integration:
/// Replace with an authoritative Supabase Edge Function call that verifies the
/// GPS arrival payload server-side, writes the completed mission row, and
/// returns the updated player XP and level.
abstract class MissionRewardService {
  Future<MissionRewardCalculation> calculateReward({
    required MissionCompletionSummary summary,
  });
}

/// Local mock XP calculation kept cleanly isolated from UI widgets.
///
/// Only computes a reward when [MissionCompletionSummary.arrivalVerified] is
/// `true`. Marks every result with `isMockReward = true` until Supabase is wired.
class MockMissionRewardService implements MissionRewardService {
  const MockMissionRewardService();

  @override
  Future<MissionRewardCalculation> calculateReward({
    required MissionCompletionSummary summary,
  }) async {
    if (!summary.arrivalVerified) {
      return const MissionRewardCalculation(
        baseXp: 0,
        paceBonusXp: 0,
        timeBonusXp: 0,
        totalXp: 0,
        isMockReward: true,
      );
    }

    const baseXp = 100;
    final paceBonusXp = switch (summary.adventurePace) {
      AdventurePace.wanderer => 25,
      AdventurePace.pathfinder => 50,
      AdventurePace.trailblazer => 75,
    };

    final totalMs = summary.totalAdventureTime.inMilliseconds;
    final elapsedMs = summary.actualTimeTaken.inMilliseconds;
    final finishedFast =
        totalMs > 0 && elapsedMs <= (totalMs * 0.75);
    final timeBonusXp = finishedFast ? 25 : 0;

    return MissionRewardCalculation(
      baseXp: baseXp,
      paceBonusXp: paceBonusXp,
      timeBonusXp: timeBonusXp,
      totalXp: baseXp + paceBonusXp + timeBonusXp,
      isMockReward: true,
    );
  }
}
