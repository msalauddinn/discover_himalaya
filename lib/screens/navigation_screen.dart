import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/adventure_models.dart';
import '../services/adventure_timer_controller.dart';
import '../services/arrival_verification_service.dart';
import '../services/destination_service.dart';
import '../services/location_service.dart';
import '../services/mission_reward_service.dart';
import '../services/navigation_controller.dart';
import '../services/routing_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/navigation_map_view.dart';
import 'mission_complete_screen.dart';

/// Full-screen in-app navigation and GPS arrival verification screen.
///
/// Keeps the explorer inside Discover Himalaya throughout route guidance,
/// live GPS tracking, total adventure countdown monitoring, and arrival checks.
class NavigationScreen extends StatefulWidget {
  final String? missionId;
  final DestinationData destination;
  final AdventurePace adventurePace;
  final TravelMode travelMode;
  final AdventureTimerController timerController;
  final LocationService? locationService;
  final RoutingService? routingService;
  final ArrivalVerificationService? arrivalVerificationService;
  final MissionRewardService rewardService;
  final NextDestinationService nextDestinationService;
  final MapTileConfig tileConfig;
  final TileProvider? tileProvider;

  const NavigationScreen({
    super.key,
    this.missionId,
    required this.destination,
    required this.adventurePace,
    required this.travelMode,
    required this.timerController,
    this.locationService,
    this.routingService,
    this.arrivalVerificationService,
    this.rewardService = const MockMissionRewardService(),
    this.nextDestinationService = const MockNextDestinationService(),
    this.tileConfig = const MapTileConfig(),
    this.tileProvider,
  });

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen>
    with WidgetsBindingObserver {
  final MapController _mapController = MapController();
  late final NavigationController _navController;

  bool _followPlayer = true;
  bool _hasTileError = false;
  bool _hasHandledCompletion = false;
  bool _hasShownTimeoutDialog = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final locationSvc =
        widget.locationService ?? const GeolocatorLocationService();
    final routingSvc = widget.routingService ?? ConfigurableRoutingService();
    final arrivalSvc = widget.arrivalVerificationService ??
        LocalGpsArrivalVerificationService(locationService: locationSvc);

    _navController = NavigationController(
      destination: widget.destination,
      adventurePace: widget.adventurePace,
      travelMode: widget.travelMode,
      timerController: widget.timerController,
      locationService: locationSvc,
      routingService: routingSvc,
      arrivalVerificationService: arrivalSvc,
    );

    _navController.onArrivalVerified = _handleArrivalVerified;
    _navController.onAdventureTimedOut = _handleAdventureTimeout;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _navController.initialize();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _navController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _navController.handleAppResumed();
    }
  }

  void _recenterMap() {
    setState(() => _followPlayer = true);
    final reading = _navController.currentReading;
    if (reading != null) {
      _mapController.move(reading.latLng, 16.5);
    } else {
      _mapController.move(
        LatLng(widget.destination.latitude, widget.destination.longitude),
        15.5,
      );
    }
  }

  void _fitRouteBounds() {
    setState(() => _followPlayer = false);
    final player = _navController.currentReading?.latLng;
    final dest = LatLng(
      widget.destination.latitude,
      widget.destination.longitude,
    );
    final points = <LatLng>[
      dest,
      ?player,
      ...?_navController.activeRoute?.polylinePoints,
    ];
    if (points.length <= 1) {
      _mapController.move(dest, 15.5);
      return;
    }
    final bounds = LatLngBounds.fromPoints(points);
    final isDegenerateBounds =
        (bounds.north - bounds.south).abs() < 1e-5 &&
        (bounds.east - bounds.west).abs() < 1e-5;
    if (isDegenerateBounds) {
      _mapController.move(dest, 17.0);
      return;
    }
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(48, 125, 48, 250),
        maxZoom: 17.5,
      ),
    );
  }

  Future<void> _onVerifyArrivalPressed() async {
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.lightImpact();
    }

    final result = await _navController.verifyArrivalManually();
    if (!mounted || result == null) return;

    switch (result.status) {
      case ArrivalVerificationStatus.verified:
        // Handled via onArrivalVerified callback.
        break;

      case ArrivalVerificationStatus.collectingReadings:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.mountainPine,
              behavior: SnackBarBehavior.floating,
              content: Text(
                'Verifying GPS fix (${result.acceptableReadingsCount}/${result.requiredReadingsCount})... Hold steady.',
                style: AppTypography.bodyText.copyWith(color: AppColors.fogWhite),
              ),
            ),
          );

      case ArrivalVerificationStatus.tooFar:
        final distLabel = _formatDistance(result.distanceMeters);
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
                "You're not at the destination yet. Keep exploring! ($distLabel away)",
                style: AppTypography.bodyText.copyWith(color: AppColors.fogWhite),
              ),
            ),
          );

      case ArrivalVerificationStatus.inaccurateSignal:
        await _showInaccurateLocationDialog();
    }
  }

  Future<void> _showInaccurateLocationDialog() async {
    if (!mounted) return;
    final retry = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.mountainPine,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: AppColors.goldenSun.withValues(alpha: 0.5),
              width: 1.2,
            ),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.gps_not_fixed_rounded,
                color: AppColors.goldenSun,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'LOCATION NOT ACCURATE',
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 17,
                    letterSpacing: 0.8,
                    color: AppColors.fogWhite,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            "We couldn't accurately verify your location. Please wait for a better GPS signal and try again.",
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
                    child: const Text('CANCEL'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const Text('TRY AGAIN'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (retry == true && mounted) {
      await _onVerifyArrivalPressed();
    }
  }

  Future<void> _handleArrivalVerified() async {
    if (_hasHandledCompletion || !mounted) return;
    _hasHandledCompletion = true;

    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.mediumImpact();
    }

    final resolvedMissionId = widget.missionId ??
        'mission_${widget.destination.id}_${DateTime.now().microsecondsSinceEpoch}';

    final currentReading = _navController.currentReading;
    final summary = MissionCompletionSummary(
      missionId: resolvedMissionId,
      destination: widget.destination,
      adventurePace: widget.adventurePace,
      travelMode: widget.travelMode,
      totalAdventureTime: widget.timerController.totalDuration,
      actualTimeTaken: widget.timerController.elapsedDuration,
      distanceTravelledMeters: _navController.reliableDistanceTravelledMeters,
      isMockTimerBaseline: widget.timerController.isMockBaseline,
      arrivalVerified: true,
      playerLatitude: currentReading?.latitude ?? widget.destination.latitude,
      playerLongitude:
          currentReading?.longitude ?? widget.destination.longitude,
    );

    final calculatedReward =
        await widget.rewardService.calculateReward(summary: summary);
    if (!mounted) return;

    final rewardResult = store.recordVerifiedMissionCompletion(
      summary: summary,
      reward: calculatedReward,
    );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MissionCompleteScreen(
          summary: summary,
          initialRewardResult: rewardResult,
          rewardService: widget.rewardService,
          nextDestinationService: widget.nextDestinationService,
        ),
      ),
    );
  }

  Future<void> _handleAdventureTimeout() async {
    if (_hasShownTimeoutDialog || _hasHandledCompletion || !mounted) return;
    _hasShownTimeoutDialog = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.mountainPine,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: AppColors.terracotta.withValues(alpha: 0.55),
            ),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.timer_off_outlined,
                color: AppColors.terracotta,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "TIME'S UP!",
                  style: AppTypography.sectionHeading.copyWith(
                    fontSize: 19,
                    color: AppColors.fogWhite,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Your total adventure countdown has expired before arrival verification could be completed.',
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.5,
            ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.terracotta,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('RETURN HOME'),
            ),
          ],
        );
      },
    );

    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _confirmQuitAdventure() async {
    final store = PlayerScope.of(context);
    if (store.preferences.hapticFeedbackEnabled) {
      HapticFeedback.selectionClick();
    }

    final shouldQuit = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.mountainPine,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: AppColors.terracotta.withValues(alpha: 0.55),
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
                  'QUIT ADVENTURE?',
                  style: AppTypography.sectionHeading.copyWith(
                    fontSize: 18,
                    letterSpacing: 0.8,
                    color: AppColors.fogWhite,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to leave this adventure? Your current progress may be lost.',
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
                    child: const Text('CONTINUE ADVENTURE'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.terracotta,
                      foregroundColor: AppColors.fogWhite,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('QUIT ADVENTURE'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (shouldQuit == true && mounted) {
      _navController.stopTracking();
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  String _formatDistance(double? meters) {
    if (meters == null) return '--';
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    final destLatLng = LatLng(
      widget.destination.latitude,
      widget.destination.longitude,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmQuitAdventure();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.deepForest,
        body: AnimatedBuilder(
          animation: Listenable.merge([_navController, widget.timerController]),
          builder: (context, _) {
            final access = _navController.accessState;

            return Stack(
              children: [
                // ── FULL-SCREEN INTERACTIVE MAP ─────────────────────────
                Positioned.fill(
                  child: NavigationMapView(
                    mapController: _mapController,
                    tileConfig: widget.tileConfig,
                    tileProvider: widget.tileProvider,
                    destinationPoint: destLatLng,
                    destinationLabel: widget.destination.name,
                    arrivalRadiusMeters: _navController
                        .arrivalVerificationService.config.arrivalRadiusMeters,
                    playerReading: _navController.currentReading,
                    routePoints:
                        _navController.activeRoute?.polylinePoints ?? const [],
                    followPlayer: _followPlayer,
                    onUserMapInteraction: () {
                      if (_followPlayer) {
                        setState(() => _followPlayer = false);
                      }
                    },
                    onTileError: () {
                      if (!_hasTileError && mounted) {
                        setState(() => _hasTileError = true);
                      }
                    },
                  ),
                ),

                // ── TOP FLOATING BAR (COUNTDOWN + QUIT ADVENTURE) ───────
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Column(
                        children: [
                          _TopNavigationHud(
                            destinationName: widget.destination.name,
                            timerController: widget.timerController,
                            onQuitTap: _confirmQuitAdventure,
                          ),
                          if (_hasTileError) ...[
                            const SizedBox(height: 8),
                            _StatusChipBanner(
                              icon: Icons.wifi_off_rounded,
                              text:
                                  'Map tiles unavailable offline. GPS tracking continues.',
                              accentColor: AppColors.goldenSun,
                            ),
                          ],
                          if (_navController.gpsStreamError != null) ...[
                            const SizedBox(height: 8),
                            _StatusChipBanner(
                              icon: Icons.gps_off_rounded,
                              text: _navController.gpsStreamError!,
                              accentColor: AppColors.terracotta,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // ── RECENTER & FIT ROUTE FLOATING CONTROLS ──────────────
                Positioned(
                  right: 16,
                  bottom: 268,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MapControlButton(
                        icon: Icons.fit_screen_rounded,
                        tooltip: 'Fit route',
                        isActive: false,
                        onTap: _fitRouteBounds,
                      ),
                      const SizedBox(height: 10),
                      _MapControlButton(
                        icon: Icons.my_location_rounded,
                        tooltip: 'Recenter on me',
                        isActive: _followPlayer,
                        onTap: _recenterMap,
                      ),
                    ],
                  ),
                ),

                // ── LOADING GPS OVERLAY ─────────────────────────────────
                if (_navController.isAcquiringLocation)
                  Positioned(
                    top: 106,
                    left: 20,
                    right: 20,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mountainPine.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.subtleBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.himalayanGreen,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Acquiring live GPS signal...',
                              style: AppTypography.supportingText.copyWith(
                                color: AppColors.fogWhite,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // ── PERMISSION / GPS SERVICE BLOCKING BANNER ────────────
                if (access != LocationAccessState.granted)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.55),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(24),
                      child: _LocationAccessCard(
                        accessState: access,
                        onRequestPermission:
                            _navController.requestPermissionAgain,
                        onOpenLocationSettings: () =>
                            _navController.locationService.openLocationSettings(),
                        onOpenAppSettings: () =>
                            _navController.locationService.openAppSettings(),
                        onQuit: _confirmQuitAdventure,
                      ),
                    ),
                  ),

                // ── BOTTOM COMPACT NAVIGATION PANEL ─────────────────────
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: _NavigationInfoPanel(
                        destination: widget.destination,
                        travelMode: widget.travelMode,
                        nextInstruction: _navController.nextInstruction,
                        distanceLabel: _formatDistance(
                          _navController.remainingDistanceMeters,
                        ),
                        etaLabel: _navController.estimatedMinutesRemaining !=
                                null
                            ? '${_navController.estimatedMinutesRemaining} min'
                            : '--',
                        isCalculatingRoute: _navController.isCalculatingRoute,
                        routeNotice: _navController.routeNotice,
                        arrivalCheck: _navController.latestArrivalCheck,
                        isVerifyingArrival: _navController.isVerifyingArrival,
                        gpsAccuracyMeters:
                            _navController.currentReading?.accuracyMeters,
                        onVerifyArrivalTap:
                            access == LocationAccessState.granted
                                ? _onVerifyArrivalPressed
                                : null,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================================
// TOP FLOATING HUD
// ============================================================================

class _TopNavigationHud extends StatelessWidget {
  final String destinationName;
  final AdventureTimerController timerController;
  final VoidCallback onQuitTap;

  const _TopNavigationHud({
    required this.destinationName,
    required this.timerController,
    required this.onQuitTap,
  });

  @override
  Widget build(BuildContext context) {
    final timerColor = switch (timerController.urgency) {
      TimerUrgency.normal => AppColors.himalayanGreen,
      TimerUrgency.warning => AppColors.goldenSun,
      TimerUrgency.critical => AppColors.terracotta,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.mountainPine.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.subtleBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.himalayanGreen.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.terrain_rounded,
              size: 18,
              color: AppColors.mistySage,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'NAVIGATING TO',
                  style: AppTypography.smallLabel.copyWith(
                    fontSize: 9.5,
                    color: AppColors.mistySage,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  destinationName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 14.5,
                    color: AppColors.fogWhite,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Total Adventure Countdown Pill (never resets)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.deepForest.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: timerColor.withValues(alpha: 0.6)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, size: 14, color: timerColor),
                const SizedBox(width: 5),
                Text(
                  timerController.formattedRemaining,
                  style: AppTypography.smallLabel.copyWith(
                    fontSize: 12,
                    color: timerColor == AppColors.himalayanGreen
                        ? AppColors.fogWhite
                        : timerColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Quit Adventure Button
          TextButton(
            onPressed: onQuitTap,
            style: TextButton.styleFrom(
              backgroundColor: AppColors.terracotta.withValues(alpha: 0.16),
              foregroundColor: AppColors.terracotta,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: AppColors.terracotta.withValues(alpha: 0.45),
                ),
              ),
            ),
            child: Text(
              'QUIT',
              style: AppTypography.smallLabel.copyWith(
                fontSize: 10.5,
                color: AppColors.terracotta,
                letterSpacing: 0.9,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChipBanner extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color accentColor;

  const _StatusChipBanner({
    required this.icon,
    required this.text,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.mountainPine.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.supportingText.copyWith(
                color: AppColors.fogWhite,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isActive;
  final VoidCallback onTap;

  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isActive ? AppColors.himalayanGreen : AppColors.mountainPine,
        borderRadius: BorderRadius.circular(14),
        elevation: 4,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isActive ? AppColors.mistySage : AppColors.subtleBorder,
              ),
            ),
            child: Icon(
              icon,
              size: 20,
              color: AppColors.fogWhite,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// BOTTOM NAVIGATION INFORMATION PANEL
// ============================================================================

class _NavigationInfoPanel extends StatelessWidget {
  final DestinationData destination;
  final TravelMode travelMode;
  final String nextInstruction;
  final String distanceLabel;
  final String etaLabel;
  final bool isCalculatingRoute;
  final String? routeNotice;
  final ArrivalCheckResult? arrivalCheck;
  final bool isVerifyingArrival;
  final double? gpsAccuracyMeters;
  final VoidCallback? onVerifyArrivalTap;

  const _NavigationInfoPanel({
    required this.destination,
    required this.travelMode,
    required this.nextInstruction,
    required this.distanceLabel,
    required this.etaLabel,
    required this.isCalculatingRoute,
    required this.routeNotice,
    required this.arrivalCheck,
    required this.isVerifyingArrival,
    required this.gpsAccuracyMeters,
    required this.onVerifyArrivalTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCollecting = arrivalCheck?.status ==
        ArrivalVerificationStatus.collectingReadings;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.mountainPine.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.himalayanGreen.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 22,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Next direction + mode pill
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.himalayanGreen.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: isCalculatingRoute
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.mistySage,
                        ),
                      )
                    : Icon(
                        travelMode.icon,
                        size: 18,
                        color: AppColors.mistySage,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NEXT: $nextInstruction',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle.copyWith(
                        fontSize: 13.5,
                        color: AppColors.fogWhite,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      gpsAccuracyMeters != null
                          ? '${travelMode.displayName} · GPS ±${gpsAccuracyMeters!.round()}m'
                          : '${travelMode.displayName} · Searching GPS',
                      style: AppTypography.supportingText.copyWith(
                        fontSize: 11,
                        color: AppColors.mistySage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (routeNotice != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.deepForest.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.goldenSun.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                routeNotice!,
                style: AppTypography.supportingText.copyWith(
                  fontSize: 11,
                  color: AppColors.warmSand,
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Distance & ETA metrics
          Row(
            children: [
              Expanded(
                child: _MetricBox(
                  label: 'DISTANCE REMAINING',
                  value: distanceLabel,
                  accentColor: AppColors.mistySage,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricBox(
                  label: 'ESTIMATED TIME',
                  value: etaLabel,
                  accentColor: AppColors.goldenSun,
                ),
              ),
            ],
          ),

          if (isCollecting && arrivalCheck != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.himalayanGreen.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.himalayanGreen.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                'Inside arrival zone — verifying GPS (${arrivalCheck!.acceptableReadingsCount}/${arrivalCheck!.requiredReadingsCount})...',
                style: AppTypography.supportingText.copyWith(
                  color: AppColors.fogWhite,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Verify Arrival CTA
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isVerifyingArrival ? null : onVerifyArrivalTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.himalayanGreen,
                foregroundColor: AppColors.fogWhite,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: isVerifyingArrival
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.fogWhite,
                      ),
                    )
                  : const Icon(Icons.verified_outlined, size: 19),
              label: Text(
                isVerifyingArrival ? 'VERIFYING GPS...' : 'VERIFY ARRIVAL',
                style: AppTypography.buttonText.copyWith(
                  fontSize: 13.5,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color accentColor;

  const _MetricBox({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.deepForest.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.subtleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.smallLabel.copyWith(
              fontSize: 9.5,
              color: AppColors.cloudGrey,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.cardTitle.copyWith(
              fontSize: 16,
              color: accentColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// PERMISSION / GPS UNAVAILABLE CARD (CASES C & D)
// ============================================================================

class _LocationAccessCard extends StatelessWidget {
  final LocationAccessState accessState;
  final VoidCallback onRequestPermission;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onQuit;

  const _LocationAccessCard({
    required this.accessState,
    required this.onRequestPermission,
    required this.onOpenLocationSettings,
    required this.onOpenAppSettings,
    required this.onQuit,
  });

  @override
  Widget build(BuildContext context) {
    final isServiceOff = accessState == LocationAccessState.serviceDisabled;
    final isDeniedForever = accessState == LocationAccessState.deniedForever;

    final title = isServiceOff
        ? 'GPS UNAVAILABLE'
        : 'LOCATION PERMISSION REQUIRED';
    final message = isServiceOff
        ? 'Device location services are turned off. Please enable GPS to navigate and verify arrival.'
        : isDeniedForever
            ? 'Location access is permanently denied. Open App Settings to enable location permission for navigation and arrival verification.'
            : 'Discover Himalaya needs location permission to show your live route and verify arrival at the destination.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.terracotta.withValues(alpha: 0.55),
          width: 1.3,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isServiceOff ? Icons.location_off_rounded : Icons.security_rounded,
            size: 36,
            color: AppColors.terracotta,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.sectionHeading.copyWith(
              fontSize: 17,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isServiceOff
                  ? onOpenLocationSettings
                  : isDeniedForever
                      ? onOpenAppSettings
                      : onRequestPermission,
              child: Text(
                isServiceOff
                    ? 'ENABLE LOCATION'
                    : isDeniedForever
                        ? 'OPEN APP SETTINGS'
                        : 'GRANT PERMISSION',
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: onQuit,
            child: const Text('QUIT ADVENTURE'),
          ),
        ],
      ),
    );
  }
}
