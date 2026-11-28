import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'adventure_pace_screen.dart';
import 'settings_screen.dart';

/// Main player hub for Discover Himalaya — Misty Highlands theme.
///
/// Displays player identity, XP level progress, mission statistics,
/// achievement badges, sample recent adventures, and the primary
/// START ADVENTURE action without persistent bottom navigation.
class PlayerDashboard extends StatefulWidget {
  const PlayerDashboard({super.key});

  @override
  State<PlayerDashboard> createState() => _PlayerDashboardState();
}

class _PlayerDashboardState extends State<PlayerDashboard> {
  bool _isStartPressed = false;

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  void _onViewAllAchievements() {
    // TODO: Navigate to AchievementsScreen when implemented.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.mountainPine,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppColors.subtleBorder),
          ),
          content: Text(
            'Full Achievements gallery will be available soon.',
            style: AppTypography.bodyText.copyWith(color: AppColors.fogWhite),
          ),
        ),
      );
  }

  void _onStartAdventure() {
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.lightImpact();
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdventurePaceSelectionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = PlayerScope.of(context);
    final profile = store.profile;

    return Scaffold(
      backgroundColor: AppColors.deepForest,
      body: SafeArea(
        child: Column(
          children: [
            _DashboardHeader(onSettingsTap: _openSettings),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PlayerProfileCard(profile: profile),
                    const SizedBox(height: 16),
                    _MissionStatsRow(
                      missionsPlayed: profile.missionsPlayed,
                      missionsCompleted: profile.missionsCompleted,
                    ),
                    const SizedBox(height: 24),
                    _SectionHeader(
                      title: 'ACHIEVEMENTS',
                      actionLabel: 'VIEW ALL',
                      onActionTap: _onViewAllAchievements,
                    ),
                    const SizedBox(height: 12),
                    _AchievementsStrip(achievements: profile.achievements),
                    const SizedBox(height: 24),
                    const _SectionHeader(
                      title: 'RECENT ADVENTURES',
                      badgeLabel: 'MOCK DATA',
                    ),
                    const SizedBox(height: 12),
                    _RecentAdventuresList(
                      adventures: profile.recentAdventures,
                    ),
                    const SizedBox(height: 24),
                    _StartAdventureButton(
                      isPressed: _isStartPressed,
                      onPressedChange: (pressed) {
                        setState(() => _isStartPressed = pressed);
                      },
                      onTap: _onStartAdventure,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// HEADER
// ============================================================================

class _DashboardHeader extends StatelessWidget {
  final VoidCallback onSettingsTap;

  const _DashboardHeader({required this.onSettingsTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.mountainPine,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.himalayanGreen.withValues(alpha: 0.45),
              ),
            ),
            child: const Icon(
              Icons.terrain_rounded,
              size: 20,
              color: AppColors.mistySage,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: AppTypography.cardTitle.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.0,
                ),
                children: const [
                  TextSpan(
                    text: 'DISCOVER ',
                    style: TextStyle(color: AppColors.fogWhite),
                  ),
                  TextSpan(
                    text: 'HIMALAYA',
                    style: TextStyle(color: AppColors.himalayanGreen),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onSettingsTap,
            tooltip: 'Settings',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.mountainPine,
              foregroundColor: AppColors.mistySage,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: AppColors.subtleBorder),
              ),
            ),
            icon: const Icon(Icons.settings_outlined, size: 22),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// PLAYER PROFILE CARD
// ============================================================================

class _PlayerProfileCard extends StatelessWidget {
  final PlayerProfile profile;

  const _PlayerProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.mountainMist.withValues(alpha: 0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Circular avatar with first character of player's name
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.himalayanGreen,
                  border: Border.all(
                    color: AppColors.goldenSun.withValues(alpha: 0.6),
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  profile.avatarInitial,
                  style: AppTypography.screenTitle.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.fogWhite,
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Name & Level title
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionHeading.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.fogWhite,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.deepForest.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.himalayanGreen.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'LEVEL ${profile.level} · ${profile.title}',
                        style: AppTypography.smallLabel.copyWith(
                          color: AppColors.mistySage,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Total XP highlight in Golden Sun
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: AppColors.goldenSun,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${profile.currentXp}',
                        style: AppTypography.screenTitle.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.goldenSun,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'TOTAL XP',
                    style: AppTypography.smallLabel.copyWith(
                      fontSize: 10,
                      color: AppColors.warmSand,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // XP progress bar toward next level
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'NEXT LEVEL PROGRESS',
                style: AppTypography.smallLabel.copyWith(
                  color: AppColors.mistySage,
                  letterSpacing: 1.0,
                ),
              ),
              Text(
                '${profile.currentXp} / ${profile.nextLevelXp} XP',
                style: AppTypography.supportingText.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.goldenSun,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: profile.levelProgress,
              minHeight: 8,
              backgroundColor: AppColors.deepForest.withValues(alpha: 0.75),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.goldenSun,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// MISSION STATISTICS
// ============================================================================

class _MissionStatsRow extends StatelessWidget {
  final int missionsPlayed;
  final int missionsCompleted;

  const _MissionStatsRow({
    required this.missionsPlayed,
    required this.missionsCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.explore_outlined,
            value: '$missionsPlayed',
            label: 'Missions Played',
            accentColor: AppColors.mistySage,
            badgeBgColor: AppColors.himalayanGreen.withValues(alpha: 0.22),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.emoji_events_outlined,
            value: '$missionsCompleted',
            label: 'Missions Completed',
            accentColor: AppColors.goldenSun,
            badgeBgColor: AppColors.goldenSun.withValues(alpha: 0.16),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color accentColor;
  final Color badgeBgColor;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.accentColor,
    required this.badgeBgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.mountainMist.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 20, color: accentColor),
              ),
              Text(
                value,
                style: AppTypography.screenTitle.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.fogWhite,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: AppTypography.supportingText.copyWith(
              color: AppColors.cloudGrey,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// SECTION HEADER
// ============================================================================

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final String? badgeLabel;

  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onActionTap,
    this.badgeLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTypography.smallLabel.copyWith(
            fontSize: 12,
            color: AppColors.mistySage,
            letterSpacing: 1.5,
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          GestureDetector(
            onTap: onActionTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
              child: Text(
                actionLabel!,
                style: AppTypography.smallLabel.copyWith(
                  color: AppColors.goldenSun,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          )
        else if (badgeLabel != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.mountainPine,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.subtleBorder),
            ),
            child: Text(
              badgeLabel!,
              style: AppTypography.smallLabel.copyWith(
                fontSize: 9,
                color: AppColors.mountainMist,
                letterSpacing: 0.8,
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// ACHIEVEMENTS SECTION
// ============================================================================

class _AchievementsStrip extends StatelessWidget {
  final List<AchievementItem> achievements;

  const _AchievementsStrip({required this.achievements});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 136,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: achievements.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          return _AchievementBadgeCard(item: achievements[index]);
        },
      ),
    );
  }
}

class _AchievementBadgeCard extends StatelessWidget {
  final AchievementItem item;

  const _AchievementBadgeCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final unlocked = item.isUnlocked;

    return Container(
      width: 126,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: unlocked
            ? AppColors.mountainPine
            : AppColors.mountainPine.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unlocked
              ? AppColors.goldenSun.withValues(alpha: 0.45)
              : AppColors.mountainMist.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: unlocked
                      ? AppColors.goldenSun.withValues(alpha: 0.18)
                      : AppColors.deepForest.withValues(alpha: 0.65),
                  border: Border.all(
                    color: unlocked
                        ? AppColors.goldenSun.withValues(alpha: 0.6)
                        : AppColors.mountainMist.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  item.icon,
                  size: 20,
                  color: unlocked
                      ? AppColors.goldenSun
                      : AppColors.mountainMist.withValues(alpha: 0.6),
                ),
              ),
              Icon(
                unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                size: 16,
                color: unlocked
                    ? AppColors.himalayanGreen
                    : AppColors.mountainMist.withValues(alpha: 0.6),
              ),
            ],
          ),
          const Spacer(),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.cardTitle.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: unlocked
                  ? AppColors.fogWhite
                  : AppColors.cloudGrey.withValues(alpha: 0.55),
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            unlocked ? 'Unlocked' : 'Locked',
            style: AppTypography.supportingText.copyWith(
              fontSize: 11,
              color: unlocked
                  ? AppColors.goldenSun
                  : AppColors.mountainMist.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// RECENT ADVENTURES SECTION
// ============================================================================

class _RecentAdventuresList extends StatelessWidget {
  final List<RecentAdventureItem> adventures;

  const _RecentAdventuresList({required this.adventures});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < adventures.length; i++) ...[
          _RecentAdventureTile(item: adventures[i]),
          if (i < adventures.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _RecentAdventureTile extends StatelessWidget {
  final RecentAdventureItem item;

  const _RecentAdventureTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final completed = item.isCompleted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.mountainMist.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: completed
                  ? AppColors.himalayanGreen.withValues(alpha: 0.24)
                  : AppColors.terracotta.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              completed
                  ? Icons.flag_rounded
                  : Icons.pause_circle_outline_rounded,
              size: 20,
              color: completed ? AppColors.mistySage : AppColors.terracotta,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 14,
                    color: AppColors.fogWhite,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.region} · ${item.relativeTime}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.supportingText.copyWith(
                    color: AppColors.mistySage.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item.xpEarned > 0 ? '+${item.xpEarned} XP' : '0 XP',
                style: AppTypography.buttonText.copyWith(
                  fontSize: 13,
                  color: item.xpEarned > 0
                      ? AppColors.goldenSun
                      : AppColors.mountainMist,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: completed
                      ? AppColors.himalayanGreen.withValues(alpha: 0.25)
                      : AppColors.terracotta.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  completed ? 'Completed' : 'Abandoned',
                  style: AppTypography.smallLabel.copyWith(
                    fontSize: 10,
                    color: completed
                        ? AppColors.mistySage
                        : AppColors.terracotta,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// MAIN ACTION BUTTON (START ADVENTURE)
// ============================================================================

class _StartAdventureButton extends StatelessWidget {
  final bool isPressed;
  final ValueChanged<bool> onPressedChange;
  final VoidCallback onTap;

  const _StartAdventureButton({
    required this.isPressed,
    required this.onPressedChange,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: isPressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Material(
        color: AppColors.himalayanGreen,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          onTapDown: (_) => onPressedChange(true),
          onTapUp: (_) => onPressedChange(false),
          onTapCancel: () => onPressedChange(false),
          borderRadius: BorderRadius.circular(16),
          splashColor: AppColors.fogWhite.withValues(alpha: 0.12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.mistySage.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.explore_rounded,
                  color: AppColors.fogWhite,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  'START ADVENTURE',
                  style: AppTypography.buttonText.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.fogWhite,
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
