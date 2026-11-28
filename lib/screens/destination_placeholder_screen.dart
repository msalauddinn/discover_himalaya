import 'package:material_ui/material_ui.dart';
import '../models/adventure_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Minimal placeholder screen reached automatically after solving a riddle.
///
/// Full destination details, Google Maps navigation, and arrival verification
/// will be implemented in a subsequent stage.
class DestinationPlaceholderScreen extends StatelessWidget {
  final AdventurePace adventurePace;
  final TravelMode travelMode;

  const DestinationPlaceholderScreen({
    super.key,
    required this.adventurePace,
    required this.travelMode,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepForest,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Center(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.mountainPine,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.goldenSun.withValues(alpha: 0.4),
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.himalayanGreen.withValues(alpha: 0.25),
                      border: Border.all(
                        color: AppColors.goldenSun.withValues(alpha: 0.6),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.place_rounded,
                      size: 34,
                      color: AppColors.goldenSun,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'DESTINATION REVEALED',
                    textAlign: TextAlign.center,
                    style: AppTypography.screenTitle.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                      color: AppColors.fogWhite,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Placeholder destination screen for ${adventurePace.displayName} (${travelMode.displayName}). Full navigation and arrival verification will be built next.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyText.copyWith(
                      color: AppColors.cloudGrey,
                    ),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
                      },
                      child: const Text('RETURN HOME'),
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
