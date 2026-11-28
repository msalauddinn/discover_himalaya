import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/adventure_models.dart';
import '../services/adventure_timer_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'navigation_screen.dart';

/// Full-screen destination reveal shown after the player solves a riddle.
///
/// Displays the discovered destination overview, a swipeable image gallery,
/// active expedition context, `START NAVIGATION` (launches in-app GPS
/// navigation), and `RETURN HOME` with leave-adventure confirmation.
class DestinationDiscoveryScreen extends StatefulWidget {
  final String? missionId;
  final DestinationData destination;
  final AdventurePace adventurePace;
  final TravelMode travelMode;
  final AdventureTimerController? timerController;
  final bool ownsTimerController;

  const DestinationDiscoveryScreen({
    super.key,
    this.missionId,
    required this.destination,
    required this.adventurePace,
    required this.travelMode,
    this.timerController,
    this.ownsTimerController = false,
  });

  @override
  State<DestinationDiscoveryScreen> createState() =>
      _DestinationDiscoveryScreenState();
}

class _DestinationDiscoveryScreenState
    extends State<DestinationDiscoveryScreen> with WidgetsBindingObserver {
  static const Map<String, String> _imageRequestHeaders = {
    'User-Agent':
        'DiscoverHimalaya/1.0 (https://github.com/msalauddinn/discover_himalaya)',
  };

  late final PageController _galleryController;
  AdventureTimerController? _fallbackTimerController;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _galleryController = PageController(viewportFraction: 0.90);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _galleryController.dispose();
    _fallbackTimerController?.dispose();
    if (widget.ownsTimerController) {
      widget.timerController?.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      (widget.timerController ?? _fallbackTimerController)?.syncWithDeadline();
    }
  }

  Future<void> _onStartNavigation() async {
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.lightImpact();
    }

    final timerController = widget.timerController ??
        (_fallbackTimerController ??= AdventureTimerController());
    if (timerController.deadline == null) {
      timerController.startMockCountdown(
        pace: widget.adventurePace,
        travelMode: widget.travelMode,
      );
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NavigationScreen(
          missionId: widget.missionId,
          destination: widget.destination,
          adventurePace: widget.adventurePace,
          travelMode: widget.travelMode,
          timerController: timerController,
        ),
      ),
    );
  }

  Future<void> _confirmAndReturnHome() async {
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.selectionClick();
    }

    final shouldLeave = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.mountainPine,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: AppColors.terracotta.withValues(alpha: 0.5),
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
                  color: AppColors.terracotta.withValues(alpha: 0.16),
                  border: Border.all(
                    color: AppColors.terracotta.withValues(alpha: 0.55),
                  ),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.terracotta,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'LEAVE ADVENTURE?',
                  style: AppTypography.sectionHeading.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppColors.fogWhite,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to return home? Your current adventure progress may be lost.',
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
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('STAY HERE'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.terracotta,
                      foregroundColor: AppColors.fogWhite,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('RETURN HOME'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (shouldLeave == true && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final destination = widget.destination;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmAndReturnHome();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.deepForest,
        body: Stack(
          children: [
            // Subtle celebratory emerald/gold aura behind top section
            Positioned(
              top: -110,
              left: -30,
              right: -30,
              height: 290,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        AppColors.himalayanGreen.withValues(alpha: 0.16),
                        AppColors.goldenSun.withValues(alpha: 0.05),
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
                  _DiscoveryTopBar(onHomeTap: _confirmAndReturnHome),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(0, 8, 0, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Destination Reveal Header & Description
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: _DestinationRevealCard(
                              destination: destination,
                              adventurePace: widget.adventurePace,
                              travelMode: widget.travelMode,
                              timerController: widget.timerController,
                            ),
                          ),

                          const SizedBox(height: 22),

                          // Section label for Gallery
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'DESTINATION GALLERY',
                                  style: AppTypography.smallLabel.copyWith(
                                    fontSize: 12,
                                    color: AppColors.mistySage,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                Text(
                                  '${_currentImageIndex + 1} / ${destination.imageUrls.length}',
                                  style: AppTypography.smallLabel.copyWith(
                                    color: AppColors.goldenSun,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Horizontally scrollable photo carousel
                          _DestinationImageGallery(
                            controller: _galleryController,
                            imageUrls: destination.imageUrls,
                            destinationName: destination.name,
                            headers: _imageRequestHeaders,
                            currentIndex: _currentImageIndex,
                            onPageChanged: (index) {
                              setState(() => _currentImageIndex = index);
                            },
                          ),

                          const SizedBox(height: 14),

                          // Page indicator dots
                          _GalleryPageIndicators(
                            count: destination.imageUrls.length,
                            currentIndex: _currentImageIndex,
                          ),

                          const SizedBox(height: 26),

                          // Action Buttons
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _StartNavigationButton(
                                  onTap: _onStartNavigation,
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _confirmAndReturnHome,
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: AppColors.mountainPine,
                                    foregroundColor: AppColors.fogWhite,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    side: BorderSide(
                                      color: AppColors.mountainMist
                                          .withValues(alpha: 0.55),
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
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// TOP APP BAR
// ============================================================================

class _DiscoveryTopBar extends StatelessWidget {
  final VoidCallback onHomeTap;

  const _DiscoveryTopBar({required this.onHomeTap});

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
                  fontSize: 15,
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
            onPressed: onHomeTap,
            tooltip: 'Return Home',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.mountainPine,
              foregroundColor: AppColors.mistySage,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: AppColors.subtleBorder),
              ),
            ),
            icon: const Icon(Icons.home_outlined, size: 21),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// DESTINATION REVEAL SECTION
// ============================================================================

class _DestinationRevealCard extends StatelessWidget {
  final DestinationData destination;
  final AdventurePace adventurePace;
  final TravelMode travelMode;
  final AdventureTimerController? timerController;

  const _DestinationRevealCard({
    required this.destination,
    required this.adventurePace,
    required this.travelMode,
    required this.timerController,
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
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.goldenSun.withValues(alpha: 0.42),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.himalayanGreen.withValues(alpha: 0.1),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Small label + live timer chip if available
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.goldenSun.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.goldenSun.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: AppColors.goldenSun,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'DESTINATION DISCOVERED',
                      style: AppTypography.smallLabel.copyWith(
                        fontSize: 10,
                        color: AppColors.goldenSun,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (timerController != null)
                AnimatedBuilder(
                  animation: timerController!,
                  builder: (_, _) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.deepForest.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.subtleBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            size: 13,
                            color: AppColors.mistySage,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            timerController!.formattedRemaining,
                            style: AppTypography.smallLabel.copyWith(
                              fontSize: 11,
                              color: AppColors.fogWhite,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Main heading: Destination Name
          Text(
            destination.name,
            style: AppTypography.heroHeading.copyWith(
              fontSize: 28,
              color: AppColors.fogWhite,
            ),
          ),

          const SizedBox(height: 6),

          // Region + travel mode chip row
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 15,
                    color: AppColors.mistySage,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    destination.region,
                    style: AppTypography.supportingText.copyWith(
                      color: AppColors.mistySage,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.deepForest.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.subtleBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      travelMode.icon,
                      size: 13,
                      color: AppColors.himalayanGreen,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${adventurePace.displayName} · ${travelMode.displayName}',
                      style: AppTypography.smallLabel.copyWith(
                        fontSize: 10,
                        color: AppColors.cloudGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Concise 2-3 line description
          Text(
            destination.description,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// DESTINATION IMAGE GALLERY (HORIZONTAL SWIPE CAROUSEL)
// ============================================================================

class _DestinationImageGallery extends StatelessWidget {
  final PageController controller;
  final List<String> imageUrls;
  final String destinationName;
  final Map<String, String> headers;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;

  const _DestinationImageGallery({
    required this.controller,
    required this.imageUrls,
    required this.destinationName,
    required this.headers,
    required this.currentIndex,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final galleryHeight = (screenHeight * 0.27).clamp(195.0, 240.0);

    return SizedBox(
      height: galleryHeight,
      child: PageView.builder(
        controller: controller,
        physics: const BouncingScrollPhysics(),
        itemCount: imageUrls.length,
        onPageChanged: onPageChanged,
        itemBuilder: (context, index) {
          return AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              double scale = 1.0;
              if (controller.position.haveDimensions) {
                final page = controller.page ?? currentIndex.toDouble();
                final distance = (page - index).abs().clamp(0.0, 1.0);
                scale = 1.0 - (distance * 0.055);
              }
              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _GalleryPhotoCard(
                imageUrl: imageUrls[index],
                photoIndex: index + 1,
                totalPhotos: imageUrls.length,
                destinationName: destinationName,
                headers: headers,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GalleryPhotoCard extends StatelessWidget {
  final String imageUrl;
  final int photoIndex;
  final int totalPhotos;
  final String destinationName;
  final Map<String, String> headers;

  const _GalleryPhotoCard({
    required this.imageUrl,
    required this.photoIndex,
    required this.totalPhotos,
    required this.destinationName,
    required this.headers,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.mountainMist.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              imageUrl,
              headers: headers,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                final expected = loadingProgress.expectedTotalBytes;
                final loaded = loadingProgress.cumulativeBytesLoaded;
                final progress = expected != null && expected > 0
                    ? (loaded / expected).clamp(0.0, 1.0)
                    : null;

                return Container(
                  color: AppColors.mountainPine,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          color: AppColors.himalayanGreen,
                          strokeWidth: 2.5,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Loading photo $photoIndex...',
                          style: AppTypography.supportingText.copyWith(
                            color: AppColors.cloudGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              errorBuilder: (context, _, _) {
                return Container(
                  color: AppColors.mountainPine,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.deepForest.withValues(alpha: 0.8),
                          border: Border.all(color: AppColors.subtleBorder),
                        ),
                        child: const Icon(
                          Icons.landscape_outlined,
                          size: 24,
                          color: AppColors.mistySage,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$destinationName · View $photoIndex',
                        textAlign: TextAlign.center,
                        style: AppTypography.cardTitle.copyWith(
                          fontSize: 14,
                          color: AppColors.fogWhite,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Photo unavailable offline',
                        textAlign: TextAlign.center,
                        style: AppTypography.supportingText.copyWith(
                          color: AppColors.mountainMist,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Subtle bottom gradient & photo badge
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 24, 14, 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      destinationName,
                      style: AppTypography.smallLabel.copyWith(
                        color: AppColors.fogWhite,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.deepForest.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$photoIndex of $totalPhotos',
                        style: AppTypography.smallLabel.copyWith(
                          fontSize: 10,
                          color: AppColors.mistySage,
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

class _GalleryPageIndicators extends StatelessWidget {
  final int count;
  final int currentIndex;

  const _GalleryPageIndicators({
    required this.count,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 7,
          height: 6,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.himalayanGreen
                : AppColors.mountainMist.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

// ============================================================================
// PRIMARY ACTION: START NAVIGATION
// ============================================================================

class _StartNavigationButton extends StatelessWidget {
  final VoidCallback onTap;

  const _StartNavigationButton({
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
        onPressed: onTap,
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
        icon: const Icon(
          Icons.navigation_rounded,
          size: 20,
          color: AppColors.fogWhite,
        ),
        label: Text(
          'START NAVIGATION',
          style: AppTypography.buttonText.copyWith(
            fontSize: 15,
            letterSpacing: 1.4,
          ),
        ),
      ),
    );
  }
}
