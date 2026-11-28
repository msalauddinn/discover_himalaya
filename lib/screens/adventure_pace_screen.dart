import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/adventure_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/travel_mode_dialog.dart';
import 'riddle_screen.dart';

/// Adventure Pace Selection screen for Discover Himalaya.
///
/// Modern quest-difficulty selection where choosing Wanderer, Pathfinder,
/// or Trailblazer opens the Travel Mode modal before launching [RiddleScreen].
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
            fontSize: 16,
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quest setup step pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.himalayanGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.himalayanGreen.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.flag_outlined,
                      size: 14,
                      color: AppColors.mistySage,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'QUEST SETUP · STEP 1 OF 2',
                      style: AppTypography.smallLabel.copyWith(
                        color: AppColors.mistySage,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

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
                  color: AppColors.cloudGrey,
                ),
              ),
              const SizedBox(height: 22),

              // Selectable pace cards
              for (int i = 0; i < AdventurePace.values.length; i++) ...[
                _AdventurePaceCard(
                  pace: AdventurePace.values[i],
                  intensityBars: i + 1,
                  isSelected: _selectedPace == AdventurePace.values[i],
                  onTap: () => _onPaceSelected(AdventurePace.values[i]),
                ),
                if (i < AdventurePace.values.length - 1)
                  const SizedBox(height: 14),
              ],

              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.mountainPine,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.subtleBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.tips_and_updates_outlined,
                      size: 19,
                      color: AppColors.goldenSun,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Select a pace above to pick your travel mode and launch the expedition timer.',
                        style: AppTypography.supportingText.copyWith(
                          color: AppColors.cloudGrey,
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
  final int intensityBars;
  final bool isSelected;
  final VoidCallback onTap;

  const _AdventurePaceCard({
    required this.pace,
    required this.intensityBars,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 190),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        gradient: isSelected
            ? LinearGradient(
                colors: [
                  pace.accentColor.withValues(alpha: 0.16),
                  AppColors.mountainPine,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isSelected ? null : AppColors.mountainPine,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? pace.accentColor
              : pace.accentColor.withValues(alpha: 0.25),
          width: isSelected ? 1.8 : 1.1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: pace.accentColor.withValues(alpha: 0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: pace.accentColor.withValues(alpha: 0.16),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: pace.accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: pace.accentColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Icon(
                    pace.icon,
                    size: 25,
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
                              color: pace.accentColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: pace.accentColor.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              pace.multiplierBadge,
                              style: AppTypography.smallLabel.copyWith(
                                fontSize: 10.5,
                                color: pace.accentColor,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Text(
                            pace.subtitle,
                            style: AppTypography.supportingText.copyWith(
                              fontWeight: FontWeight.w600,
                              color: pace.accentColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Subtle 3-bar challenge meter
                          Row(
                            children: List.generate(3, (index) {
                              final filled = index < intensityBars;
                              return Container(
                                width: 10,
                                height: 4,
                                margin: const EdgeInsets.only(right: 3),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  color: filled
                                      ? pace.accentColor
                                      : AppColors.mountainMist
                                          .withValues(alpha: 0.3),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        pace.description,
                        style: AppTypography.bodyText.copyWith(
                          fontSize: 13,
                          color: AppColors.cloudGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: pace.accentColor,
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
