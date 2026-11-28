import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Player-selected pace for the Himalayan adventure.
///
/// Later used on the backend to calculate the authoritative deadline:
/// `Total Adventure Time = (Google Maps Travel Duration × paceMultiplier) + Riddle Solving Allowance`
enum AdventurePace {
  wanderer(
    title: 'WANDERER',
    displayName: 'Wanderer',
    subtitle: 'Unhurried & Scenic',
    description:
        'Take in the misty tea gardens and mountain vistas with generous extra time.',
    paceMultiplier: 1.5,
    multiplierBadge: '1.5× Time',
    icon: Icons.hiking_rounded,
    accentColor: AppColors.mistySage,
  ),
  pathfinder(
    title: 'PATHFINDER',
    displayName: 'Pathfinder',
    subtitle: 'Balanced Exploration',
    description:
        'A steady rhythm between solving highland riddles and navigating the trails.',
    paceMultiplier: 1.2,
    multiplierBadge: '1.2× Time',
    icon: Icons.explore_outlined,
    accentColor: AppColors.himalayanGreen,
  ),
  trailblazer(
    title: 'TRAILBLAZER',
    displayName: 'Trailblazer',
    subtitle: 'Fast & Challenging',
    description:
        'Test your instincts against the clock with standard travel allowance.',
    paceMultiplier: 1.0,
    multiplierBadge: '1.0× Time',
    icon: Icons.bolt_rounded,
    accentColor: AppColors.goldenSun,
  );

  final String title;
  final String displayName;
  final String subtitle;
  final String description;
  final double paceMultiplier;
  final String multiplierBadge;
  final IconData icon;
  final Color accentColor;

  const AdventurePace({
    required this.title,
    required this.displayName,
    required this.subtitle,
    required this.description,
    required this.paceMultiplier,
    required this.multiplierBadge,
    required this.icon,
    required this.accentColor,
  });
}

/// Player-selected mode of transport for travelling to the revealed destination.
///
/// Passed to the backend alongside [AdventurePace] so Google Maps can compute
/// travel duration for the chosen mode.
enum TravelMode {
  walk(
    title: 'WALK',
    displayName: 'Walk',
    description: 'Explore the journey on foot.',
    icon: Icons.directions_walk_rounded,
  ),
  car(
    title: 'CAR',
    displayName: 'Car',
    description: 'Travel comfortably by car.',
    icon: Icons.directions_car_outlined,
  ),
  motorbike(
    title: 'MOTORBIKE',
    displayName: 'Motorbike',
    description: 'Explore the roads on two wheels.',
    icon: Icons.two_wheeler_rounded,
  );

  final String title;
  final String displayName;
  final String description;
  final IconData icon;

  const TravelMode({
    required this.title,
    required this.displayName,
    required this.description,
    required this.icon,
  });
}

/// Represents a single adventure riddle retrieved from the riddle service.
class RiddleData {
  final String id;
  final String regionHint;
  final String riddleText;
  final bool isMockData;

  const RiddleData({
    required this.id,
    required this.regionHint,
    required this.riddleText,
    this.isMockData = true,
  });
}

/// Represents a progressive hint returned by the hint service.
class HintItem {
  final int number;
  final String text;

  const HintItem({
    required this.number,
    required this.text,
  });
}

/// Result returned by the answer validation service.
///
/// [destination] is populated only when [isCorrect] is `true`, keeping
/// destination names, coordinates, and photos hidden until the riddle is solved.
class AnswerValidationResult {
  final bool isCorrect;
  final DestinationData? destination;

  const AnswerValidationResult({
    required this.isCorrect,
    this.destination,
  });
}

/// Revealed destination details associated with a solved riddle.
///
/// Future Integration:
/// Retrieved from Supabase PostgreSQL and Supabase Storage once the backend
/// verifies the player's answer.
class DestinationData {
  final String id;
  final String name;
  final String region;
  final String description;
  final List<String> imageUrls;
  final double latitude;
  final double longitude;
  final bool isMockData;

  const DestinationData({
    required this.id,
    required this.name,
    required this.region,
    required this.description,
    required this.imageUrls,
    required this.latitude,
    required this.longitude,
    this.isMockData = true,
  });

  String get formattedCoordinates =>
      '${latitude.toStringAsFixed(4)}° N, ${longitude.toStringAsFixed(4)}° E';
}

/// Verified mission completion telemetry passed from [NavigationScreen] to
/// [MissionCompleteScreen].
class MissionCompletionSummary {
  final String missionId;
  final DestinationData destination;
  final AdventurePace adventurePace;
  final TravelMode travelMode;
  final Duration totalAdventureTime;
  final Duration actualTimeTaken;
  final double? distanceTravelledMeters;
  final bool isMockTimerBaseline;
  final bool arrivalVerified;
  final double? playerLatitude;
  final double? playerLongitude;

  const MissionCompletionSummary({
    required this.missionId,
    required this.destination,
    required this.adventurePace,
    required this.travelMode,
    required this.totalAdventureTime,
    required this.actualTimeTaken,
    required this.isMockTimerBaseline,
    required this.arrivalVerified,
    this.distanceTravelledMeters,
    this.playerLatitude,
    this.playerLongitude,
  });
}

/// Reward breakdown calculated by [MissionRewardService].
class MissionRewardCalculation {
  final int baseXp;
  final int paceBonusXp;
  final int timeBonusXp;
  final int totalXp;
  final bool isMockReward;

  const MissionRewardCalculation({
    required this.baseXp,
    required this.paceBonusXp,
    required this.timeBonusXp,
    required this.totalXp,
    this.isMockReward = true,
  });
}

/// Idempotent result of recording a completed mission into [PlayerStore].
class MissionRewardResult {
  final int xpEarned;
  final int previousXp;
  final int newTotalXp;
  final int nextLevelXp;
  final int previousLevel;
  final int newLevel;
  final String newTitle;
  final bool didLevelUp;
  final bool alreadyAwarded;
  final bool isMockReward;

  const MissionRewardResult({
    required this.xpEarned,
    required this.previousXp,
    required this.newTotalXp,
    required this.nextLevelXp,
    required this.previousLevel,
    required this.newLevel,
    required this.newTitle,
    required this.didLevelUp,
    required this.alreadyAwarded,
    this.isMockReward = true,
  });
}
