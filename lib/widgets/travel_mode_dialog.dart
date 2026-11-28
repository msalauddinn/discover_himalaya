import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/adventure_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Displays a Misty Highlands themed dialog allowing the player to choose
/// how they will travel to the destination once the riddle is solved.
///
/// Returns the confirmed [TravelMode], or `null` if cancelled/dismissed.
Future<TravelMode?> showTravelModeDialog(
  BuildContext context, {
  required AdventurePace selectedPace,
}) {
  return showDialog<TravelMode>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => _TravelModeDialog(selectedPace: selectedPace),
  );
}

class _TravelModeDialog extends StatefulWidget {
  final AdventurePace selectedPace;

  const _TravelModeDialog({required this.selectedPace});

  @override
  State<_TravelModeDialog> createState() => _TravelModeDialogState();
}

class _TravelModeDialogState extends State<_TravelModeDialog> {
  TravelMode? _selectedMode;

  void _selectMode(TravelMode mode) {
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() => _selectedMode = mode);
  }

  void _onContinue() {
    final mode = _selectedMode;
    if (mode == null) return;
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.lightImpact();
    }
    Navigator.of(context).pop(mode);
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = _selectedMode != null;

    return Dialog(
      backgroundColor: AppColors.mountainPine,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: AppColors.mountainMist.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pace context pill + close icon
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.deepForest.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: widget.selectedPace.accentColor
                            .withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.selectedPace.icon,
                          size: 14,
                          color: widget.selectedPace.accentColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${widget.selectedPace.title} · ${widget.selectedPace.multiplierBadge}',
                          style: AppTypography.smallLabel.copyWith(
                            fontSize: 10,
                            color: widget.selectedPace.accentColor,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: AppColors.mistySage,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Heading
              Text(
                'CHOOSE YOUR TRAVEL MODE',
                style: AppTypography.sectionHeading.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: AppColors.fogWhite,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'How will you explore the Himalayas?',
                style: AppTypography.bodyText.copyWith(
                  color: AppColors.cloudGrey.withValues(alpha: 0.9),
                ),
              ),

              const SizedBox(height: 18),

              // Three selectable travel modes
              for (int i = 0; i < TravelMode.values.length; i++) ...[
                _TravelModeOptionTile(
                  mode: TravelMode.values[i],
                  isSelected: _selectedMode == TravelMode.values[i],
                  onTap: () => _selectMode(TravelMode.values[i]),
                ),
                if (i < TravelMode.values.length - 1)
                  const SizedBox(height: 10),
              ],

              const SizedBox(height: 22),

              // CONTINUE button (disabled until an option is selected)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: canContinue ? _onContinue : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.himalayanGreen,
                    disabledBackgroundColor:
                        AppColors.deepForest.withValues(alpha: 0.55),
                    foregroundColor: AppColors.fogWhite,
                    disabledForegroundColor:
                        AppColors.mountainMist.withValues(alpha: 0.55),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: canContinue
                            ? AppColors.mistySage.withValues(alpha: 0.35)
                            : AppColors.mountainMist.withValues(alpha: 0.18),
                      ),
                    ),
                  ),
                  child: Text(
                    'CONTINUE',
                    style: AppTypography.buttonText.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: canContinue
                          ? AppColors.fogWhite
                          : AppColors.mountainMist.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TravelModeOptionTile extends StatelessWidget {
  final TravelMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  const _TravelModeOptionTile({
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.himalayanGreen.withValues(alpha: 0.24)
            : AppColors.deepForest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? AppColors.himalayanGreen
              : AppColors.mountainMist.withValues(alpha: 0.25),
          width: isSelected ? 1.8 : 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: AppColors.himalayanGreen.withValues(alpha: 0.16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.himalayanGreen
                        : AppColors.mountainPine,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.mistySage.withValues(alpha: 0.5)
                          : AppColors.subtleBorder,
                    ),
                  ),
                  child: Icon(
                    mode.icon,
                    size: 22,
                    color: isSelected
                        ? AppColors.fogWhite
                        : AppColors.mistySage,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mode.title,
                        style: AppTypography.cardTitle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.fogWhite,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        mode.description,
                        style: AppTypography.supportingText.copyWith(
                          color: isSelected
                              ? AppColors.fogWhite.withValues(alpha: 0.85)
                              : AppColors.cloudGrey.withValues(alpha: 0.82),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppColors.himalayanGreen
                        : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.mistySage
                          : AppColors.mountainMist.withValues(alpha: 0.55),
                      width: 1.8,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: AppColors.fogWhite,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
