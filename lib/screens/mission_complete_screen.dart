import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/adventure_models.dart';
import '../services/adventure_timer_controller.dart';
import '../services/destination_service.dart';
import '../services/mission_reward_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/leaderboard_coming_soon_dialog.dart';
import '../widgets/travel_mode_dialog.dart';
import 'riddle_screen.dart';

/// Celebratory Mission Complete screen displayed ONLY after GPS arrival
/// verification succeeds.
///
/// Displays celebration visuals, XP rewards, compact adventure summary,
/// the Leaderboard entry point, `NEXT MISSION` (retaining pace while choosing a
/// fresh travel mode for the nearest eligible destination), and `RETURN HOME`.
class MissionCompleteScreen extends StatefulWidget {
  final MissionCompletionSummary summary;
  final MissionRewardResult? initialRewardResult;
  final MissionRewardService rewardService;
  final NextDestinationService nextDestinationService;

  const MissionCompleteScreen({
    super.key,
    required this.summary,
    this.initialRewardResult,
    this.rewardService = const MockMissionRewardService(),
    this.nextDestinationService = const MockNextDestinationService(),
  });

  @override
  State<MissionCompleteScreen> createState() => _MissionCompleteScreenState();
}

class _MissionCompleteScreenState extends State<MissionCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _celebrationController;
  late final Animation<double> _pulseAnimation;

  MissionRewardResult? _rewardResult;
  bool _hasAttemptedRewardRecord = false;
  bool _isPreparingNextMission = false;

  @override
  void initState() {
    super.initState();
    _rewardResult = widget.initialRewardResult;

    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();

    _pulseAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.72, end: 1.08)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.08, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 35,
      ),
    ]).animate(_celebrationController);

    if (_rewardResult == null && widget.summary.arrivalVerified) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ensureMissionRecordedOnce();
      });
    }
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    super.dispose();
  }

  Future<void> _ensureMissionRecordedOnce() async {
    if (_hasAttemptedRewardRecord || !mounted) return;
    _hasAttemptedRewardRecord = true;

    final store = PlayerScope.of(context);
    if (!widget.summary.arrivalVerified ||
        store.hasCompletedMission(widget.summary.missionId)) {
      return;
    }

    final calc = await widget.rewardService.calculateReward(
      summary: widget.summary,
    );
    if (!mounted) return;

    final result = store.recordVerifiedMissionCompletion(
      summary: widget.summary,
      reward: calc,
    );
    setState(() {
      _rewardResult = result;
    });
  }

  Future<void> _onNextMissionPressed() async {
    if (_isPreparingNextMission || !mounted) return;
    setState(() => _isPreparingNextMission = true);

    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.lightImpact();
    }

    try {
      final playerLat =
          widget.summary.playerLatitude ?? widget.summary.destination.latitude;
      final playerLng = widget.summary.playerLongitude ??
          widget.summary.destination.longitude;

      final selection =
          await widget.nextDestinationService.selectNextDestination(
        playerLatitude: playerLat,
        playerLongitude: playerLng,
        completedDestinationIds: store.completedDestinationIds,
        justCompletedDestinationId: widget.summary.destination.id,
      );

      if (!mounted) return;
      setState(() => _isPreparingNextMission = false);

      if (!selection.hasDestination) {
        await _showNoNewDestinationsDialog();
        return;
      }

      // Preserve the previous adventure pace while asking for a fresh travel mode.
      final retainedPace = widget.summary.adventurePace;
      final selectedTravelMode = await showTravelModeDialog(
        context,
        selectedPace: retainedPace,
      );

      if (selectedTravelMode == null || !mounted) return;

      final nextTimer = AdventureTimerController()
        ..startMockCountdown(
          pace: retainedPace,
          travelMode: selectedTravelMode,
        );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => RiddleScreen(
            adventurePace: retainedPace,
            travelMode: selectedTravelMode,
            targetDestinationId: selection.destinationId,
            timerController: nextTimer,
            ownsTimerController: true,
          ),
        ),
        (route) => route.isFirst,
      );
    } finally {
      if (mounted) {
        setState(() => _isPreparingNextMission = false);
      }
    }
  }

  Future<void> _showNoNewDestinationsDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.mountainPine,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: AppColors.mistySage.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.himalayanGreen.withValues(alpha: 0.16),
                  border: Border.all(
                    color: AppColors.himalayanGreen.withValues(alpha: 0.55),
                  ),
                ),
                child: const Icon(
                  Icons.explore_off_outlined,
                  color: AppColors.mistySage,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'NO NEW DESTINATIONS',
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
            "You've explored all currently available nearby destinations. More adventures are coming soon!",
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
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('RETURN TO DASHBOARD'),
              ),
            ),
          ],
        );
      },
    );
  }

  void _returnHome() {
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.selectionClick();
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  String _formatDurationReadable(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 86400 * 7);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m ${seconds}s';
    }
    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }

  String _formatDistanceTravelled(double? meters) {
    if (meters == null) return 'Unavailable (no GPS trail)';
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  @override
  Widget build(BuildContext context) {
    final store = PlayerScope.of(context);
    final profile = store.profile;
    final summary = widget.summary;
    final xpEarned = _rewardResult?.xpEarned ?? 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _returnHome();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.deepForest,
        body: Stack(
          children: [
            // Celebratory radial aura behind top celebration banner
            Positioned(
              top: -110,
              left: -40,
              right: -40,
              height: 320,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        AppColors.goldenSun.withValues(alpha: 0.2),
                        AppColors.himalayanGreen.withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── A. CELEBRATION SECTION ──────────────────────────────
                    _CelebrationHeaderCard(
                      pulseAnimation: _pulseAnimation,
                      destination: summary.destination,
                      arrivalVerified: summary.arrivalVerified,
                    ),

                    const SizedBox(height: 16),

                    // ── B. XP REWARDS SECTION ───────────────────────────────
                    _XpRewardCard(
                      xpEarned: xpEarned,
                      didLevelUp: _rewardResult?.didLevelUp ?? false,
                      profile: profile,
                      isMockReward: _rewardResult?.isMockReward ?? true,
                    ),

                    const SizedBox(height: 16),

                    // ── C. ADVENTURE SUMMARY SECTION ────────────────────────
                    _AdventureSummaryCard(
                      destinationName: summary.destination.name,
                      paceLabel: summary.adventurePace.displayName,
                      travelModeLabel: summary.travelMode.displayName,
                      totalTimeLabel: summary.isMockTimerBaseline
                          ? '${_formatDurationReadable(summary.totalAdventureTime)} (Mock)'
                          : _formatDurationReadable(summary.totalAdventureTime),
                      actualTimeLabel:
                          _formatDurationReadable(summary.actualTimeTaken),
                      distanceLabel: _formatDistanceTravelled(
                        summary.distanceTravelledMeters,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ── D. LEADERBOARD ENTRY SECTION ────────────────────────
                    LeaderboardEntryCard(
                      description: 'See how you rank among fellow explorers.',
                      showComingSoonBadge: false,
                      onViewLeaderboardTap: () =>
                          showLeaderboardComingSoonDialog(context),
                    ),

                    const SizedBox(height: 22),

                    // ── 3 & 4. PRIMARY & SECONDARY ACTIONS ──────────────────
                    _NextMissionButton(
                      isLoading: _isPreparingNextMission,
                      retainedPace: summary.adventurePace,
                      onTap: _onNextMissionPressed,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _returnHome,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.mountainPine,
                        foregroundColor: AppColors.fogWhite,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(
                          color: AppColors.mountainMist.withValues(alpha: 0.55),
                          width: 1.3,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(
                        Icons.home_outlined,
                        size: 20,
                        color: AppColors.mistySage,
                      ),
                      label: Text(
                        'RETURN HOME',
                        style: AppTypography.buttonText.copyWith(
                          fontSize: 14,
                          letterSpacing: 1.3,
                        ),
                      ),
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
// CELEBRATION HEADER CARD
// ============================================================================

class _CelebrationHeaderCard extends StatelessWidget {
  final Animation<double> pulseAnimation;
  final DestinationData destination;
  final bool arrivalVerified;

  const _CelebrationHeaderCard({
    required this.pulseAnimation,
    required this.destination,
    required this.arrivalVerified,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.elevatedSurface, AppColors.mountainPine],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.goldenSun.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.goldenSun.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Animated celebration emblem with subtle sparkle accents
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: -4,
                right: -18,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: AppColors.goldenSun.withValues(alpha: 0.85),
                ),
              ),
              Positioned(
                bottom: 4,
                left: -20,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 15,
                  color: AppColors.mistySage.withValues(alpha: 0.8),
                ),
              ),
              ScaleTransition(
                scale: pulseAnimation,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        AppColors.goldenSun.withValues(alpha: 0.25),
                        AppColors.himalayanGreen.withValues(alpha: 0.2),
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
                        color: AppColors.goldenSun.withValues(alpha: 0.28),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    size: 42,
                    color: AppColors.goldenSun,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.himalayanGreen.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.himalayanGreen.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 14,
                  color: AppColors.mistySage,
                ),
                const SizedBox(width: 6),
                Text(
                  arrivalVerified ? 'GPS ARRIVAL VERIFIED' : 'UNVERIFIED',
                  style: AppTypography.smallLabel.copyWith(
                    fontSize: 10.5,
                    color: AppColors.mistySage,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Text(
            'MISSION COMPLETED!',
            textAlign: TextAlign.center,
            style: AppTypography.heroHeading.copyWith(
              fontSize: 26,
              letterSpacing: 1.0,
              color: AppColors.fogWhite,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            "Amazing work, explorer! You've successfully discovered another hidden treasure of the Himalayas.",
            textAlign: TextAlign.center,
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.deepForest.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.subtleBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.place_rounded,
                  size: 18,
                  color: AppColors.goldenSun,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    destination.name,
                    textAlign: TextAlign.center,
                    style: AppTypography.cardTitle.copyWith(
                      fontSize: 15,
                      color: AppColors.fogWhite,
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
// XP REWARD CARD
// ============================================================================

class _XpRewardCard extends StatelessWidget {
  final int xpEarned;
  final bool didLevelUp;
  final PlayerProfile profile;
  final bool isMockReward;

  const _XpRewardCard({
    required this.xpEarned,
    required this.didLevelUp,
    required this.profile,
    required this.isMockReward,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.goldenSun.withValues(alpha: 0.42),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'XP REWARD',
                style: AppTypography.smallLabel.copyWith(
                  fontSize: 11,
                  color: AppColors.mistySage,
                  letterSpacing: 1.4,
                ),
              ),
              const Spacer(),
              if (didLevelUp)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.goldenSun.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.goldenSun),
                  ),
                  child: Text(
                    'LEVEL UP!',
                    style: AppTypography.smallLabel.copyWith(
                      fontSize: 9.5,
                      color: AppColors.goldenSun,
                    ),
                  ),
                ),
              if (isMockReward)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.deepForest.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.subtleBorder),
                  ),
                  child: Text(
                    'MOCK REWARD',
                    style: AppTypography.smallLabel.copyWith(
                      fontSize: 9,
                      color: AppColors.mountainMist,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.goldenSun.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.goldenSun.withValues(alpha: 0.55),
                  ),
                ),
                child: TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: xpEarned),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, animatedXp, _) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          size: 24,
                          color: AppColors.goldenSun,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '+$animatedXp XP',
                          style: AppTypography.screenTitle.copyWith(
                            fontSize: 22,
                            color: AppColors.goldenSun,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LEVEL ${profile.level} · ${profile.title}',
                      style: AppTypography.smallLabel.copyWith(
                        fontSize: 11,
                        color: AppColors.fogWhite,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${profile.currentXp} / ${profile.nextLevelXp} XP',
                      style: AppTypography.supportingText.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.mistySage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            height: 9,
            decoration: BoxDecoration(
              color: AppColors.deepForest.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.subtleBorder),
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
// ADVENTURE SUMMARY CARD
// ============================================================================

class _AdventureSummaryCard extends StatelessWidget {
  final String destinationName;
  final String paceLabel;
  final String travelModeLabel;
  final String totalTimeLabel;
  final String actualTimeLabel;
  final String distanceLabel;

  const _AdventureSummaryCard({
    required this.destinationName,
    required this.paceLabel,
    required this.travelModeLabel,
    required this.totalTimeLabel,
    required this.actualTimeLabel,
    required this.distanceLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.subtleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ADVENTURE SUMMARY',
            style: AppTypography.smallLabel.copyWith(
              fontSize: 11,
              color: AppColors.mistySage,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          _SummaryRow(
            icon: Icons.place_outlined,
            label: 'Destination',
            value: destinationName,
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            icon: Icons.speed_rounded,
            label: 'Adventure Pace',
            value: paceLabel,
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            icon: Icons.directions_outlined,
            label: 'Travel Mode',
            value: travelModeLabel,
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            icon: Icons.timer_outlined,
            label: 'Total Adventure Time',
            value: totalTimeLabel,
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            icon: Icons.schedule_rounded,
            label: 'Actual Time Taken',
            value: actualTimeLabel,
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            icon: Icons.route_outlined,
            label: 'Distance Travelled',
            value: distanceLabel,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.mistySage),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: AppTypography.supportingText.copyWith(
              color: AppColors.cloudGrey,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.cardTitle.copyWith(
              fontSize: 13.5,
              color: AppColors.fogWhite,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// NEXT MISSION CTA BUTTON
// ============================================================================

class _NextMissionButton extends StatelessWidget {
  final bool isLoading;
  final AdventurePace retainedPace;
  final VoidCallback onTap;

  const _NextMissionButton({
    required this.isLoading,
    required this.retainedPace,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [AppColors.himalayanGreen, AppColors.emeraldDeep],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.himalayanGreen.withValues(alpha: 0.34),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: AppColors.fogWhite,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: AppColors.mistySage.withValues(alpha: 0.45),
            ),
          ),
        ),
        icon: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.fogWhite,
                ),
              )
            : const Icon(Icons.explore_rounded, size: 20),
        label: Text(
          isLoading ? 'FINDING NEXT MISSION...' : 'NEXT MISSION',
          style: AppTypography.buttonText.copyWith(
            fontSize: 15,
            letterSpacing: 1.4,
          ),
        ),
      ),
    );
  }
}
