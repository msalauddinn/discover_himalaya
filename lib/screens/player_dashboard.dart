import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/leaderboard_coming_soon_dialog.dart';
import 'adventure_pace_screen.dart';
import 'settings_screen.dart';

/// Main player hub for Discover Himalaya.
///
/// Modern gamified explorer HUD displaying level, XP bar, mission stats,
/// achievement badges, recent adventures, and the primary START ADVENTURE CTA.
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
      body: Stack(
        children: [
          // Subtle top ambient HUD glow
          Positioned(
            top: -120,
            left: -40,
            right: -40,
            height: 300,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      AppColors.himalayanGreen.withValues(alpha: 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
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
                        const SizedBox(height: 14),
                        _MissionStatsRow(
                          missionsPlayed: profile.missionsPlayed,
                          missionsCompleted: profile.missionsCompleted,
                        ),
                        const SizedBox(height: 22),
                        _StartAdventureButton(
                          isPressed: _isStartPressed,
                          onPressedChange: (pressed) {
                            setState(() => _isStartPressed = pressed);
                          },
                          onTap: _onStartAdventure,
                        ),
                        const SizedBox(height: 26),
                        _SectionHeader(
                          title: 'ACHIEVEMENTS',
                          actionLabel: 'VIEW ALL',
                          onActionTap: _onViewAllAchievements,
                        ),
                        const SizedBox(height: 12),
                        _AchievementsStrip(achievements: profile.achievements),
                        const SizedBox(height: 24),
                        LeaderboardEntryCard(
                          description:
                              'Your journey among fellow explorers starts here.',
                          showComingSoonBadge: true,
                          onViewLeaderboardTap: () =>
                              showLeaderboardComingSoonDialog(context),
                        ),
                        const SizedBox(height: 24),
                        const _SectionHeader(
                          title: 'RECENT ADVENTURES',
                          badgeLabel: 'MOCK DATA',
                        ),
                        const SizedBox(height: 12),
                        _RecentAdventuresList(
                          adventures: profile.recentAdventures,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.himalayanGreen.withValues(alpha: 0.3),
                  AppColors.mountainPine,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.himalayanGreen.withValues(alpha: 0.55),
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
                  letterSpacing: 1.8,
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
            icon: const Icon(Icons.settings_outlined, size: 21),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// PLAYER PROFILE HUD CARD
// ============================================================================

class _PlayerProfileCard extends StatelessWidget {
  final PlayerProfile profile;

  const _PlayerProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final progressPct = (profile.levelProgress * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.elevatedSurface, AppColors.mountainPine],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.himalayanGreen.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.himalayanGreen.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar with level pill badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [
                          AppColors.himalayanGreen,
                          AppColors.emeraldDeep,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: AppColors.goldenSun,
                        width: 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.goldenSun.withValues(alpha: 0.25),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      profile.avatarInitial,
                      style: AppTypography.screenTitle.copyWith(
                        fontSize: 24,
                        color: AppColors.fogWhite,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -4,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.goldenSun,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'LVL ${profile.level}',
                          style: AppTypography.smallLabel.copyWith(
                            fontSize: 9,
                            color: AppColors.deepForest,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),

              // Name & Rank badge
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
                        color: AppColors.deepForest.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.mistySage.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        profile.title,
                        style: AppTypography.smallLabel.copyWith(
                          fontSize: 10,
                          color: AppColors.mistySage,
                          letterSpacing: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Total XP highlight
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.goldenSun.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.goldenSun.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: AppColors.goldenSun,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${profile.currentXp}',
                          style: AppTypography.screenTitle.copyWith(
                            fontSize: 21,
                            color: AppColors.goldenSun,
                            height: 1.05,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'TOTAL XP',
                      style: AppTypography.smallLabel.copyWith(
                        fontSize: 9,
                        color: AppColors.warmSand,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // XP Progress header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'NEXT LEVEL PROGRESS · $progressPct%',
                style: AppTypography.smallLabel.copyWith(
                  fontSize: 10,
                  color: AppColors.mistySage,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                '${profile.currentXp} / ${profile.nextLevelXp} XP',
                style: AppTypography.supportingText.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldenSun,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Glowing XP progress bar
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.deepForest.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.mountainMist.withValues(alpha: 0.25),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: profile.levelProgress,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.himalayanGreen, AppColors.goldenSun],
                      ),
                    ),
                  ),
                ),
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
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.emoji_events_outlined,
            value: '$missionsCompleted',
            label: 'Completed',
            accentColor: AppColors.goldenSun,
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

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 21, color: accentColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppTypography.screenTitle.copyWith(
                    fontSize: 24,
                    color: AppColors.fogWhite,
                    height: 1.05,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.supportingText.copyWith(
                    color: AppColors.cloudGrey,
                  ),
                ),
              ],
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
      height: 134,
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
      width: 130,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: unlocked
            ? AppColors.mountainPine
            : AppColors.mountainPine.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unlocked
              ? AppColors.goldenSun.withValues(alpha: 0.5)
              : AppColors.mountainMist.withValues(alpha: 0.22),
          width: 1.1,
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
                      ? AppColors.goldenSun.withValues(alpha: 0.16)
                      : AppColors.deepForest.withValues(alpha: 0.75),
                  border: Border.all(
                    color: unlocked
                        ? AppColors.goldenSun
                        : AppColors.mountainMist.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  item.icon,
                  size: 20,
                  color: unlocked
                      ? AppColors.goldenSun
                      : AppColors.mountainMist.withValues(alpha: 0.65),
                ),
              ),
              Icon(
                unlocked
                    ? Icons.verified_rounded
                    : Icons.lock_outline_rounded,
                size: 16,
                color: unlocked
                    ? AppColors.himalayanGreen
                    : AppColors.mountainMist.withValues(alpha: 0.65),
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
              color: unlocked
                  ? AppColors.fogWhite
                  : AppColors.cloudGrey.withValues(alpha: 0.55),
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            unlocked ? 'UNLOCKED' : 'LOCKED',
            style: AppTypography.smallLabel.copyWith(
              fontSize: 9.5,
              color: unlocked
                  ? AppColors.goldenSun
                  : AppColors.mountainMist.withValues(alpha: 0.8),
              letterSpacing: 0.8,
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
    final statusColor =
        completed ? AppColors.himalayanGreen : AppColors.terracotta;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.mountainMist.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.35),
              ),
            ),
            child: Icon(
              completed
                  ? Icons.flag_rounded
                  : Icons.pause_circle_outline_rounded,
              size: 20,
              color: statusColor,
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
                    color: AppColors.cloudGrey.withValues(alpha: 0.8),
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
                  color: statusColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  completed ? 'Completed' : 'Abandoned',
                  style: AppTypography.smallLabel.copyWith(
                    fontSize: 10,
                    color: statusColor,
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
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [AppColors.himalayanGreen, AppColors.emeraldDeep],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.himalayanGreen.withValues(alpha: 0.34),
              blurRadius: 20,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onTapDown: (_) => onPressedChange(true),
            onTapUp: (_) => onPressedChange(false),
            onTapCancel: () => onPressedChange(false),
            borderRadius: BorderRadius.circular(18),
            splashColor: AppColors.fogWhite.withValues(alpha: 0.14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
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
                      color: AppColors.fogWhite,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
