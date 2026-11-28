import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/adventure_models.dart';
import '../services/adventure_timer_controller.dart';
import '../services/destination_service.dart';
import '../services/riddle_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'destination_discovery_screen.dart';

/// Active gameplay screen where the explorer solves a highland riddle
/// under the unified adventure countdown timer.
class RiddleScreen extends StatefulWidget {
  final AdventurePace adventurePace;
  final TravelMode travelMode;
  final String? missionId;
  final String? targetDestinationId;
  final RiddleService riddleService;
  final HintService hintService;
  final AnswerValidationService answerValidationService;
  final AdventureTimerController? timerController;
  final bool ownsTimerController;

  const RiddleScreen({
    super.key,
    required this.adventurePace,
    required this.travelMode,
    this.missionId,
    this.targetDestinationId,
    this.riddleService = const MockRiddleService(),
    this.hintService = const MockHintService(),
    this.answerValidationService = const MockAnswerValidationService(),
    this.timerController,
    this.ownsTimerController = false,
  });

  @override
  State<RiddleScreen> createState() => _RiddleScreenState();
}

class _RiddleScreenState extends State<RiddleScreen>
    with WidgetsBindingObserver {
  late final String _missionId;
  late final AdventureTimerController _timerController;
  late final bool _ownsTimerController;
  final TextEditingController _answerController = TextEditingController();
  final FocusNode _answerFocusNode = FocusNode();

  RiddleData? _riddle;
  bool _isLoadingRiddle = true;
  String? _riddleError;

  final List<HintItem> _revealedHints = [];
  bool _isRequestingHint = false;

  bool _isValidatingAnswer = false;
  bool _isSolved = false;
  bool _hasNavigatedAfterSolve = false;
  bool _handedOffTimerController = false;
  String? _answerInputError;

  Timer? _successAutoNavTimer;

  int get _remainingHintsCount =>
      (HintService.maxHints - _revealedHints.length)
          .clamp(0, HintService.maxHints);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _missionId = widget.missionId ??
        'mission_${DateTime.now().microsecondsSinceEpoch}';
    _ownsTimerController =
        widget.timerController == null || widget.ownsTimerController;
    _timerController = widget.timerController ?? AdventureTimerController();
    if (_timerController.deadline == null) {
      _timerController.startMockCountdown(
        pace: widget.adventurePace,
        travelMode: widget.travelMode,
      );
    }

    _loadRiddle();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _successAutoNavTimer?.cancel();
    _answerController.dispose();
    _answerFocusNode.dispose();
    if (_ownsTimerController && !_handedOffTimerController) {
      _timerController.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _timerController.syncWithDeadline();
    }
  }

  Future<void> _loadRiddle() async {
    setState(() {
      _isLoadingRiddle = true;
      _riddleError = null;
    });

    try {
      final riddle = await widget.riddleService.fetchRiddle(
        pace: widget.adventurePace,
        travelMode: widget.travelMode,
        targetDestinationId: widget.targetDestinationId,
      );
      if (!mounted) return;
      setState(() {
        _riddle = riddle;
        _isLoadingRiddle = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingRiddle = false;
        _riddleError = 'Unable to load the mystery right now.';
      });
    }
  }

  Future<void> _onRevealHint() async {
    final riddle = _riddle;
    if (riddle == null ||
        _isRequestingHint ||
        _isSolved ||
        _revealedHints.length >= HintService.maxHints) {
      return;
    }

    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.selectionClick();
    }

    setState(() => _isRequestingHint = true);

    try {
      final nextHintNumber = _revealedHints.length + 1;
      final hint = await widget.hintService.requestHint(
        riddleId: riddle.id,
        hintNumber: nextHintNumber,
      );
      if (!mounted) return;
      setState(() {
        _revealedHints.add(hint);
        _isRequestingHint = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isRequestingHint = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.mountainPine,
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Could not fetch hint. Please try again.',
              style: AppTypography.bodyText.copyWith(color: AppColors.fogWhite),
            ),
          ),
        );
    }
  }

  Future<void> _onSubmitAnswer() async {
    final riddle = _riddle;
    if (riddle == null || _isValidatingAnswer || _isSolved) return;

    final trimmed = _answerController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _answerInputError = 'Please enter your answer before submitting.';
      });
      return;
    }

    FocusScope.of(context).unfocus();

    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.lightImpact();
    }

    setState(() {
      _answerInputError = null;
      _isValidatingAnswer = true;
    });

    try {
      final result = await widget.answerValidationService.validateAnswer(
        riddleId: riddle.id,
        submittedAnswer: trimmed,
      );
      if (!mounted) return;

      setState(() => _isValidatingAnswer = false);

      if (result.isCorrect) {
        final destination = result.destination ??
            await const MockDestinationService()
                .fetchDestinationByRiddleId(riddle.id);
        await _handleCorrectAnswer(destination);
      } else {
        await _showIncorrectAnswerDialog();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isValidatingAnswer = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.mountainPine,
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Unable to verify answer right now. Please try again.',
              style: AppTypography.bodyText.copyWith(color: AppColors.fogWhite),
            ),
          ),
        );
    }
  }

  Future<void> _showIncorrectAnswerDialog() async {
    if (!mounted || _isSolved) return;

    final action = await showDialog<_IncorrectDialogAction>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.mountainPine,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: AppColors.terracotta.withValues(alpha: 0.55),
              width: 1.3,
            ),
          ),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.terracotta.withValues(alpha: 0.16),
                  border: Border.all(
                    color: AppColors.terracotta.withValues(alpha: 0.6),
                  ),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: AppColors.terracotta,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'NOT QUITE!',
                  style: AppTypography.sectionHeading.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppColors.fogWhite,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            "That's not the right answer. Don't give up, explorer!",
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.5,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext)
                        .pop(_IncorrectDialogAction.returnHome),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('RETURN HOME'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext)
                        .pop(_IncorrectDialogAction.tryAgain),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('TRY AGAIN'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (action == _IncorrectDialogAction.returnHome) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (action == _IncorrectDialogAction.tryAgain) {
      _answerFocusNode.requestFocus();
    }
  }

  Future<void> _handleCorrectAnswer(DestinationData destination) async {
    if (_isSolved || _hasNavigatedAfterSolve || !mounted) return;
    setState(() => _isSolved = true);

    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.mediumImpact();
    }

    final dialogFuture = showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      builder: (_) => const _MysterySolvedDialog(),
    );

    _successAutoNavTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted || _hasNavigatedAfterSolve) return;
      _hasNavigatedAfterSolve = true;
      _handedOffTimerController = _ownsTimerController;

      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      }
      navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => DestinationDiscoveryScreen(
            missionId: _missionId,
            destination: destination,
            adventurePace: widget.adventurePace,
            travelMode: widget.travelMode,
            timerController: _timerController,
            ownsTimerController: _handedOffTimerController,
          ),
        ),
      );
    });

    await dialogFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepForest,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: AppColors.deepForest,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: _isSolved ? null : () => Navigator.of(context).pop(),
          tooltip: 'Back',
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: AppColors.fogWhite,
          ),
        ),
        title: Text(
          'ACTIVE EXPEDITION',
          style: AppTypography.cardTitle.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
            color: AppColors.fogWhite,
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AdventureSelectionStrip(
                  pace: widget.adventurePace,
                  travelMode: widget.travelMode,
                ),
                const SizedBox(height: 18),

                Center(
                  child: _CircularCountdownTimer(
                    controller: _timerController,
                  ),
                ),
                const SizedBox(height: 18),

                const _TotalAdventureTimeCard(),
                const SizedBox(height: 24),

                const _SectionHeading(title: 'THE MYSTERY AWAITS'),
                const SizedBox(height: 12),
                _RiddleCard(
                  isLoading: _isLoadingRiddle,
                  errorMessage: _riddleError,
                  riddle: _riddle,
                  onRetry: _loadRiddle,
                ),
                const SizedBox(height: 24),

                _HintHeaderRow(remainingHints: _remainingHintsCount),
                const SizedBox(height: 12),
                _RevealHintButton(
                  remainingHints: _remainingHintsCount,
                  isLoading: _isRequestingHint,
                  isDisabled: _isLoadingRiddle ||
                      _riddle == null ||
                      _isSolved ||
                      _remainingHintsCount == 0,
                  onPressed: _onRevealHint,
                ),
                if (_revealedHints.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  for (int i = 0; i < _revealedHints.length; i++) ...[
                    _HintCard(hint: _revealedHints[i]),
                    if (i < _revealedHints.length - 1)
                      const SizedBox(height: 10),
                  ],
                ],
                const SizedBox(height: 26),

                const _SectionHeading(title: 'YOUR ANSWER'),
                const SizedBox(height: 12),
                _AnswerSection(
                  controller: _answerController,
                  focusNode: _answerFocusNode,
                  errorText: _answerInputError,
                  isValidating: _isValidatingAnswer,
                  isSolved: _isSolved,
                  isRiddleReady: !_isLoadingRiddle && _riddle != null,
                  onChanged: () {
                    if (_answerInputError != null) {
                      setState(() => _answerInputError = null);
                    }
                  },
                  onSubmit: _onSubmitAnswer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _IncorrectDialogAction {
  tryAgain,
  returnHome,
}

// ============================================================================
// SELECTED PACE & TRAVEL MODE SUMMARY STRIP
// ============================================================================

class _AdventureSelectionStrip extends StatelessWidget {
  final AdventurePace pace;
  final TravelMode travelMode;

  const _AdventureSelectionStrip({
    required this.pace,
    required this.travelMode,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _ContextPill(
          icon: pace.icon,
          label: '${pace.displayName} (${pace.multiplierBadge})',
          accentColor: pace.accentColor,
        ),
        _ContextPill(
          icon: travelMode.icon,
          label: travelMode.displayName,
          accentColor: AppColors.mistySage,
        ),
      ],
    );
  }
}

class _ContextPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accentColor;

  const _ContextPill({
    required this.icon,
    required this.label,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: accentColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.smallLabel.copyWith(
              color: AppColors.fogWhite,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// CIRCULAR COUNTDOWN TIMER
// ============================================================================

class _CircularCountdownTimer extends StatelessWidget {
  final AdventureTimerController controller;

  const _CircularCountdownTimer({required this.controller});

  Color _ringColorForUrgency(TimerUrgency urgency) {
    return switch (urgency) {
      TimerUrgency.normal => AppColors.himalayanGreen,
      TimerUrgency.warning => AppColors.goldenSun,
      TimerUrgency.critical => AppColors.terracotta,
    };
  }

  Color _textColorForUrgency(TimerUrgency urgency) {
    return switch (urgency) {
      TimerUrgency.normal => AppColors.fogWhite,
      TimerUrgency.warning => AppColors.goldenSun,
      TimerUrgency.critical => AppColors.terracotta,
    };
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final diameter = (screenWidth * 0.48).clamp(168.0, 212.0);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final ringColor = _ringColorForUrgency(controller.urgency);
        final timeColor = _textColorForUrgency(controller.urgency);

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                ringColor.withValues(alpha: 0.14),
                AppColors.mountainPine,
              ],
            ),
            border: Border.all(
              color: ringColor.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: ringColor.withValues(alpha: 0.22),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: SizedBox(
            width: diameter,
            height: diameter,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: controller.progress),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              builder: (context, animatedProgress, child) {
                return CustomPaint(
                  painter: _CircularTimerPainter(
                    progress: animatedProgress,
                    activeColor: ringColor,
                    trackColor: AppColors.deepForest,
                    accentTickColor: AppColors.mistySage.withValues(alpha: 0.28),
                  ),
                  child: child,
                );
              },
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.formattedRemaining,
                      style: AppTypography.timer.copyWith(
                        fontSize: 34,
                        color: timeColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'TIME REMAINING',
                      style: AppTypography.smallLabel.copyWith(
                        fontSize: 10,
                        color: AppColors.mistySage,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CircularTimerPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;
  final Color accentTickColor;

  const _CircularTimerPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
    required this.accentTickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 11.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Subtle compass tick dots around inner HUD ring
    final tickRadius = radius - 14;
    final tickPaint = Paint()
      ..color = accentTickColor
      ..style = PaintingStyle.fill;
    for (int i = 0; i < 12; i++) {
      final angle = (i * 2 * math.pi) / 12;
      final dx = center.dx + tickRadius * math.cos(angle);
      final dy = center.dy + tickRadius * math.sin(angle);
      canvas.drawCircle(Offset(dx, dy), i % 3 == 0 ? 1.8 : 1.0, tickPaint);
    }

    if (progress <= 0) return;

    final progressPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularTimerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}

// ============================================================================
// TOTAL ADVENTURE TIME EXPLANATION (ALWAYS VISIBLE)
// ============================================================================

class _TotalAdventureTimeCard extends StatelessWidget {
  const _TotalAdventureTimeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.goldenSun.withValues(alpha: 0.42),
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.goldenSun.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.hourglass_bottom_rounded,
                  size: 18,
                  color: AppColors.goldenSun,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'YOUR TOTAL ADVENTURE TIME',
                  style: AppTypography.smallLabel.copyWith(
                    fontSize: 12,
                    color: AppColors.goldenSun,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Your countdown includes BOTH:',
            style: AppTypography.bodyText.copyWith(
              color: AppColors.fogWhite,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          const _AdventureTimeBullet(
            icon: Icons.psychology_outlined,
            text: 'Solving the riddle',
          ),
          const SizedBox(height: 8),
          const _AdventureTimeBullet(
            icon: Icons.directions_rounded,
            text: 'Travelling to the destination and verifying your arrival',
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.deepForest.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.goldenSun.withValues(alpha: 0.2),
              ),
            ),
            child: Text(
              'Manage your time wisely, explorer!',
              style: AppTypography.supportingText.copyWith(
                color: AppColors.warmSand,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdventureTimeBullet extends StatelessWidget {
  final IconData icon;
  final String text;

  const _AdventureTimeBullet({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 18, color: AppColors.mistySage),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// RIDDLE CARD
// ============================================================================

class _SectionHeading extends StatelessWidget {
  final String title;

  const _SectionHeading({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTypography.smallLabel.copyWith(
        fontSize: 12,
        color: AppColors.mistySage,
        letterSpacing: 1.5,
      ),
    );
  }
}

class _RiddleCard extends StatelessWidget {
  final bool isLoading;
  final String? errorMessage;
  final RiddleData? riddle;
  final VoidCallback onRetry;

  const _RiddleCard({
    required this.isLoading,
    required this.errorMessage,
    required this.riddle,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.elevatedSurface, AppColors.mountainPine],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.himalayanGreen.withValues(alpha: 0.48),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.himalayanGreen.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: isLoading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.mistySage,
                  strokeWidth: 2.5,
                ),
              ),
            )
          : errorMessage != null || riddle == null
              ? Column(
                  children: [
                    Text(
                      errorMessage ?? 'No riddle available.',
                      style: AppTypography.bodyText.copyWith(
                        color: AppColors.terracotta,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: onRetry,
                      child: const Text('RETRY'),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_stories_outlined,
                              size: 18,
                              color: AppColors.goldenSun,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'HIGHLAND CLUE',
                              style: AppTypography.smallLabel.copyWith(
                                color: AppColors.goldenSun,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                        if (riddle!.isMockData)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.deepForest.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.subtleBorder),
                            ),
                            child: Text(
                              'MOCK DATA',
                              style: AppTypography.smallLabel.copyWith(
                                fontSize: 9,
                                color: AppColors.mountainMist,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      riddle!.riddleText,
                      style: AppTypography.bodyText.copyWith(
                        fontSize: 15.5,
                        color: AppColors.fogWhite,
                        height: 1.65,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
    );
  }
}

// ============================================================================
// HINT SYSTEM
// ============================================================================

class _HintHeaderRow extends StatelessWidget {
  final int remainingHints;

  const _HintHeaderRow({required this.remainingHints});

  @override
  Widget build(BuildContext context) {
    final hintWord = remainingHints == 1 ? 'HINT' : 'HINTS';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const _SectionHeading(title: 'NEED A LITTLE GUIDANCE?'),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.mountainPine,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: remainingHints > 0
                  ? AppColors.goldenSun.withValues(alpha: 0.45)
                  : AppColors.subtleBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < HintService.maxHints; i++) ...[
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < remainingHints
                        ? AppColors.goldenSun
                        : AppColors.mountainMist.withValues(alpha: 0.35),
                  ),
                ),
              ],
              const SizedBox(width: 3),
              Text(
                '$remainingHints $hintWord REMAINING',
                style: AppTypography.smallLabel.copyWith(
                  fontSize: 10,
                  color: remainingHints > 0
                      ? AppColors.goldenSun
                      : AppColors.mountainMist,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RevealHintButton extends StatelessWidget {
  final int remainingHints;
  final bool isLoading;
  final bool isDisabled;
  final VoidCallback onPressed;

  const _RevealHintButton({
    required this.remainingHints,
    required this.isLoading,
    required this.isDisabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final label = isLoading
        ? 'REQUESTING HINT...'
        : remainingHints == 0
            ? 'ALL HINTS REVEALED'
            : 'REVEAL HINT';

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: (isDisabled || isLoading) ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.mountainPine,
          foregroundColor: AppColors.goldenSun,
          disabledForegroundColor:
              AppColors.mountainMist.withValues(alpha: 0.65),
          side: BorderSide(
            color: (isDisabled || isLoading)
                ? AppColors.subtleBorder
                : AppColors.goldenSun.withValues(alpha: 0.65),
            width: 1.3,
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.goldenSun,
                ),
              )
            else
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 18,
                color: isDisabled
                    ? AppColors.mountainMist.withValues(alpha: 0.65)
                    : AppColors.goldenSun,
              ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTypography.buttonText.copyWith(
                fontSize: 13,
                letterSpacing: 1.1,
                color: (isDisabled || isLoading)
                    ? AppColors.mountainMist.withValues(alpha: 0.7)
                    : AppColors.goldenSun,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  final HintItem hint;

  const _HintCard({required this.hint});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.goldenSun.withValues(alpha: 0.38),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.goldenSun.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              'HINT ${hint.number}',
              style: AppTypography.smallLabel.copyWith(
                fontSize: 10,
                color: AppColors.goldenSun,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              hint.text,
              style: AppTypography.bodyText.copyWith(
                fontSize: 13.5,
                color: AppColors.fogWhite.withValues(alpha: 0.94),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ANSWER INPUT SECTION
// ============================================================================

class _AnswerSection extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? errorText;
  final bool isValidating;
  final bool isSolved;
  final bool isRiddleReady;
  final VoidCallback onChanged;
  final VoidCallback onSubmit;

  const _AnswerSection({
    required this.controller,
    required this.focusNode,
    required this.errorText,
    required this.isValidating,
    required this.isSolved,
    required this.isRiddleReady,
    required this.onChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final canInteract = isRiddleReady && !isValidating && !isSolved;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: canInteract,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          scrollPadding: const EdgeInsets.only(bottom: 120),
          style: AppTypography.bodyText.copyWith(
            fontSize: 15,
            color: AppColors.fogWhite,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: 'Enter your answer...',
            errorText: errorText,
            filled: true,
            fillColor: AppColors.mountainPine,
            hintStyle: AppTypography.bodyText.copyWith(
              color: AppColors.mountainMist.withValues(alpha: 0.85),
            ),
            prefixIcon: const Icon(
              Icons.edit_note_rounded,
              color: AppColors.mistySage,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.subtleBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.subtleBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.himalayanGreen,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.terracotta,
                width: 1.5,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.terracotta,
                width: 2,
              ),
            ),
          ),
          onChanged: (_) => onChanged(),
          onSubmitted: (_) {
            if (canInteract) onSubmit();
          },
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: canInteract
                ? const LinearGradient(
                    colors: [AppColors.himalayanGreen, AppColors.emeraldDeep],
                  )
                : null,
            boxShadow: canInteract
                ? [
                    BoxShadow(
                      color: AppColors.himalayanGreen.withValues(alpha: 0.3),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: ElevatedButton(
            onPressed: canInteract ? onSubmit : null,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  canInteract ? Colors.transparent : AppColors.mountainPine,
              shadowColor: Colors.transparent,
              disabledBackgroundColor:
                  AppColors.mountainPine.withValues(alpha: 0.7),
              padding: const EdgeInsets.symmetric(vertical: 17),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: canInteract
                      ? AppColors.mistySage.withValues(alpha: 0.45)
                      : AppColors.subtleBorder,
                ),
              ),
            ),
            child: isValidating
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.fogWhite,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'VALIDATING...',
                        style: AppTypography.buttonText.copyWith(
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  )
                : Text(
                    'SUBMIT ANSWER',
                    style: AppTypography.buttonText.copyWith(
                      fontSize: 14,
                      letterSpacing: 1.5,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SUCCESS DIALOG (AUTO-DISMISSES AFTER ~1.5s, NO BUTTONS)
// ============================================================================

class _MysterySolvedDialog extends StatefulWidget {
  const _MysterySolvedDialog();

  @override
  State<_MysterySolvedDialog> createState() => _MysterySolvedDialogState();
}

class _MysterySolvedDialogState extends State<_MysterySolvedDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: FadeTransition(
        opacity: _fade,
        child: ScaleTransition(
          scale: _scale,
          child: Dialog(
            backgroundColor: AppColors.mountainPine,
            insetPadding: const EdgeInsets.symmetric(horizontal: 28),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color: AppColors.goldenSun.withValues(alpha: 0.65),
                width: 1.6,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.goldenSun.withValues(alpha: 0.3),
                          AppColors.himalayanGreen.withValues(alpha: 0.25),
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.goldenSun,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.goldenSun.withValues(alpha: 0.28),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 36,
                      color: AppColors.goldenSun,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'MYSTERY SOLVED!',
                    textAlign: TextAlign.center,
                    style: AppTypography.sectionHeading.copyWith(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: AppColors.fogWhite,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Excellent work, explorer. You've uncovered the secret!",
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyText.copyWith(
                      color: AppColors.cloudGrey,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 56,
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: const LinearGradient(
                        colors: [
                          AppColors.himalayanGreen,
                          AppColors.goldenSun,
                        ],
                      ),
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
