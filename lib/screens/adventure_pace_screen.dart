import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/adventure_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/travel_mode_dialog.dart';
import 'riddle_screen.dart';

/// Adventure Pace Selection screen for Discover Himalaya — Misty Highlands theme.
///
/// Allows the player to select Wanderer, Pathfinder, or Trailblazer, then
/// immediately opens the Travel Mode selection dialog before launching [RiddleScreen].
class AdventurePaceSelectionScreen extends StatefulWidget {
  const AdventurePaceSelectionScreen({super.key});

  @override
  State<AdventurePaceSelectionScreen> createState() =>
      _AdventurePaceSelectionScreenState();
}

class _AdventurePaceSelectionScreenState
    extends State<AdventurePaceSelectionScreen> {
  AdventurePace? _selectedPace;

  Future<void> _onPaceSelected(AdventurePace pace) async {
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.lightImpact();
    }

    setState(() => _selectedPace = pace);

    final selectedMode = await showTravelModeDialog(
      context,
      selectedPace: pace,
    );

    if (selectedMode == null || !mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RiddleScreen(
          adventurePace: pace,
          travelMode: selectedMode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepForest,
      appBar: AppBar(
        backgroundColor: AppColors.deepForest,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Back',
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: AppColors.fogWhite,
          ),
        ),
        title: Text(
          'ADVENTURE PACE',
          style: AppTypography.cardTitle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
            color: AppColors.fogWhite,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Eyebrow badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.mountainPine,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.subtleBorder),
                ),
                child: Text(
                  'STEP 1 OF 2 · TRAIL RHYTHM',
                  style: AppTypography.smallLabel.copyWith(
                    color: AppColors.mistySage,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Title & subtitle
              Text(
                'Choose Your Adventure Pace',
                style: AppTypography.screenTitle.copyWith(
                  color: AppColors.fogWhite,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your pace sets how generous your total adventure countdown will be across both riddle solving and reaching the destination.',
                style: AppTypography.bodyText.copyWith(
                  color: AppColors.cloudGrey.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 22),

              // Three selectable pace cards
              for (int i = 0; i < AdventurePace.values.length; i++) ...[
                _AdventurePaceCard(
                  pace: AdventurePace.values[i],
                  isSelected: _selectedPace == AdventurePace.values[i],
                  onTap: () => _onPaceSelected(AdventurePace.values[i]),
                ),
                if (i < AdventurePace.values.length - 1)
                  const SizedBox(height: 14),
              ],

              const SizedBox(height: 22),

              // Helpful info card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.mountainPine.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.mountainMist.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: AppColors.mistySage,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tap any pace above to choose your travel mode and begin your expedition.',
                        style: AppTypography.supportingText.copyWith(
                          color: AppColors.cloudGrey.withValues(alpha: 0.85),
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdventurePaceCard extends StatelessWidget {
  final AdventurePace pace;
  final bool isSelected;
  final VoidCallback onTap;

  const _AdventurePaceCard({
    required this.pace,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.mountainPine
            : AppColors.mountainPine.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? pace.accentColor
              : AppColors.mountainMist.withValues(alpha: 0.28),
          width: isSelected ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: pace.accentColor.withValues(alpha: 0.15),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: pace.accentColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: pace.accentColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(
                    pace.icon,
                    size: 26,
                    color: pace.accentColor,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              pace.title,
                              style: AppTypography.cardTitle.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: AppColors.fogWhite,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.deepForest.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: pace.accentColor.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Text(
                              pace.multiplierBadge,
                              style: AppTypography.smallLabel.copyWith(
                                fontSize: 11,
                                color: pace.accentColor,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pace.subtitle,
                        style: AppTypography.supportingText.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.mistySage,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        pace.description,
                        style: AppTypography.bodyText.copyWith(
                          fontSize: 13,
                          color: AppColors.cloudGrey.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.mistySage,
                    size: 22,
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
