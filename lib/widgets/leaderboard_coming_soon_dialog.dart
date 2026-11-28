import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Shared Coming Soon modal used by both [PlayerDashboard] and
/// [MissionCompleteScreen] when the player taps `VIEW LEADERBOARD`.
Future<void> showLeaderboardComingSoonDialog(BuildContext context) {
  final store = PlayerScope.of(context);
  if (store.preferences.hapticFeedbackEnabled) {
    HapticFeedback.selectionClick();
  }

  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.mountainPine,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: AppColors.goldenSun.withValues(alpha: 0.5),
            width: 1.3,
          ),
        ),
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.goldenSun.withValues(alpha: 0.16),
                border: Border.all(
                  color: AppColors.goldenSun.withValues(alpha: 0.55),
                ),
              ),
              child: const Icon(
                Icons.leaderboard_rounded,
                color: AppColors.goldenSun,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'LEADERBOARD COMING SOON',
                style: AppTypography.sectionHeading.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.fogWhite,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'The explorer rankings are on their way! Keep completing adventures and earning XP. Your journey will soon be visible among fellow explorers.',
          style: AppTypography.bodyText.copyWith(
            color: AppColors.cloudGrey,
            height: 1.5,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.himalayanGreen,
                foregroundColor: AppColors.fogWhite,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'GOT IT',
                style: AppTypography.buttonText.copyWith(
                  fontSize: 14,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Reusable Leaderboard preview card used on [PlayerDashboard] and
/// [MissionCompleteScreen].
class LeaderboardEntryCard extends StatelessWidget {
  final String description;
  final bool showComingSoonBadge;
  final VoidCallback onViewLeaderboardTap;

  const LeaderboardEntryCard({
    super.key,
    required this.description,
    required this.onViewLeaderboardTap,
    this.showComingSoonBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.elevatedSurface, AppColors.mountainPine],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.goldenSun.withValues(alpha: 0.38),
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.goldenSun.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.goldenSun.withValues(alpha: 0.45),
                  ),
                ),
                child: const Icon(
                  Icons.leaderboard_rounded,
                  size: 20,
                  color: AppColors.goldenSun,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'LEADERBOARD',
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 15,
                    letterSpacing: 1.2,
                    color: AppColors.fogWhite,
                  ),
                ),
              ),
              if (showComingSoonBadge)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.goldenSun.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.goldenSun.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    'COMING SOON',
                    style: AppTypography.smallLabel.copyWith(
                      fontSize: 9.5,
                      color: AppColors.goldenSun,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onViewLeaderboardTap,
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.deepForest.withValues(alpha: 0.65),
                foregroundColor: AppColors.goldenSun,
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: BorderSide(
                  color: AppColors.goldenSun.withValues(alpha: 0.55),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.emoji_events_outlined, size: 18),
              label: Text(
                'VIEW LEADERBOARD',
                style: AppTypography.buttonText.copyWith(
                  fontSize: 13,
                  color: AppColors.goldenSun,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
