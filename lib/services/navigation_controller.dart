import 'dart:async';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../models/adventure_models.dart';
import 'adventure_timer_controller.dart';
import 'arrival_verification_service.dart';
import 'location_service.dart';
import 'routing_service.dart';

/// Coordinates live GPS tracking, route calculation, off-route detection,
/// adventure timeout monitoring, and GPS arrival verification.
class NavigationController extends ChangeNotifier {
  static const double offRouteThresholdMeters = 45.0;
  static const double minMovementForRecalcMeters = 20.0;
  static const Duration routeRecalcCooldown = Duration(seconds: 15);

  final DestinationData destination;
  final AdventurePace adventurePace;
  final TravelMode travelMode;
  final AdventureTimerController timerController;
  final LocationService locationService;
  final RoutingService routingService;
  final ArrivalVerificationService arrivalVerificationService;

  StreamSubscription<GpsReading>? _positionSub;
  bool _disposed = false;
  bool _started = false;
  bool _hasRequestedPermissionOnce = false;
  bool _hasTimedOut = false;

  LocationAccessState _accessState = LocationAccessState.granted;
  bool _isAcquiringLocation = true;
  bool _isCalculatingRoute = false;
  bool _isVerifyingArrival = false;
  bool _isArrived = false;

  GpsReading? _currentReading;
  RouteData? _activeRoute;
  String? _routeNotice;
  RouteFailureReason? _routeFailureReason;
  double? _remainingDistanceMeters;
  int? _estimatedMinutesRemaining;

  LatLng? _lastRouteOrigin;
  DateTime? _lastRouteRequestAt;

  ArrivalCheckResult? _latestArrivalCheck;
  String? _gpsStreamError;

  double _distanceTravelledMeters = 0.0;
  LatLng? _lastAcceptedTrackPoint;
  int _acceptedTrackPointsCount = 0;

  NavigationController({
    required this.destination,
    required this.adventurePace,
    required this.travelMode,
    required this.timerController,
    required this.locationService,
    required this.routingService,
    required this.arrivalVerificationService,
  }) {
    timerController.addListener(_onTimerTick);
  }

  LocationAccessState get accessState => _accessState;
  bool get isAcquiringLocation => _isAcquiringLocation;
  bool get isCalculatingRoute => _isCalculatingRoute;
  bool get isVerifyingArrival => _isVerifyingArrival;
  bool get isArrived => _isArrived;
  bool get hasTimedOut => _hasTimedOut;

  GpsReading? get currentReading => _currentReading;
  RouteData? get activeRoute => _activeRoute;
  String? get routeNotice => _routeNotice;
  RouteFailureReason? get routeFailureReason => _routeFailureReason;
  double? get remainingDistanceMeters => _remainingDistanceMeters;
  int? get estimatedMinutesRemaining => _estimatedMinutesRemaining;
  ArrivalCheckResult? get latestArrivalCheck => _latestArrivalCheck;
  String? get gpsStreamError => _gpsStreamError;

  /// Accumulated distance travelled across reliable GPS fixes, or `null` if
  /// insufficient GPS trail points were recorded during this session.
  double? get reliableDistanceTravelledMeters =>
      _acceptedTrackPointsCount >= 2 ? _distanceTravelledMeters : null;

  LatLng get destinationLatLng =>
      LatLng(destination.latitude, destination.longitude);

  String get nextInstruction {
    if (_activeRoute != null) {
      return _activeRoute!.nextInstruction;
    }
    if (_currentReading != null) {
      return 'Head towards ${destination.name} using live GPS distance';
    }
    return 'Waiting for GPS signal...';
  }

  /// Callback triggered once when consecutive GPS checks confirm arrival.
  VoidCallback? onArrivalVerified;

  /// Callback triggered once if the overall adventure countdown expires.
  VoidCallback? onAdventureTimedOut;

  Future<void> initialize() async {
    if (_started || _disposed) return;
    _started = true;
    if (timerController.isExpired) {
      _onTimerTick();
      return;
    }
    await refreshPermissionsAndStartTracking(requestIfNeeded: true);
  }

  Future<LocationAccessState> _safeCheckAccess({
    required bool requestPermission,
  }) async {
    try {
      return await locationService.checkAccess(
        requestPermission: requestPermission,
      );
    } catch (_) {
      return LocationAccessState.serviceDisabled;
    }
  }

  Future<void> refreshPermissionsAndStartTracking({
    required bool requestIfNeeded,
  }) async {
    if (_disposed || _isArrived || _hasTimedOut) return;

    final shouldPrompt = requestIfNeeded && !_hasRequestedPermissionOnce;
    if (shouldPrompt) {
      _hasRequestedPermissionOnce = true;
    }

    _accessState = await _safeCheckAccess(requestPermission: shouldPrompt);
    _safeNotify();

    if (_accessState != LocationAccessState.granted) {
      _isAcquiringLocation = false;
      _safeNotify();
      return;
    }

    await _acquireInitialPositionAndRoute();
    _startPositionStream();
  }

  Future<void> requestPermissionAgain() async {
    if (_disposed) return;
    _accessState = await _safeCheckAccess(requestPermission: true);
    _safeNotify();
    if (_accessState == LocationAccessState.granted) {
      await _acquireInitialPositionAndRoute();
      _startPositionStream();
    }
  }

  Future<void> handleAppResumed() async {
    if (_disposed || _isArrived || _hasTimedOut) return;
    timerController.syncWithDeadline();
    if (timerController.isExpired) {
      _onTimerTick();
      return;
    }

    final access = await _safeCheckAccess(requestPermission: false);
    _accessState = access;
    if (access != LocationAccessState.granted) {
      _positionSub?.cancel();
      _positionSub = null;
      _safeNotify();
      return;
    }

    try {
      final reading = await locationService.getCurrentReading();
      if (_disposed) return;
      await _processReading(reading, forceRouteRecalculation: true);
    } catch (_) {
      // Keep listening on stream; show notice only if no position yet.
      if (_currentReading == null) {
        _gpsStreamError = 'Reacquiring GPS signal...';
        _safeNotify();
      }
    }

    if (_positionSub == null) {
      _startPositionStream();
    }
  }

  Future<void> _acquireInitialPositionAndRoute() async {
    if (_disposed) return;
    _isAcquiringLocation = _currentReading == null;
    _gpsStreamError = null;
    _safeNotify();

    try {
      final reading = await locationService.getCurrentReading();
      if (_disposed) return;
      _isAcquiringLocation = false;
      await _processReading(reading, forceRouteRecalculation: true);
    } catch (_) {
      if (_disposed) return;
      _isAcquiringLocation = false;
      _gpsStreamError = 'Unable to get current GPS position yet. Waiting for signal...';
      _safeNotify();
    }
  }

  void _startPositionStream() {
    _positionSub?.cancel();
    _positionSub = locationService
        .watchReadings(distanceFilterMeters: 5)
        .listen(
      (reading) {
        if (_disposed || _isArrived || _hasTimedOut) return;
        _gpsStreamError = null;
        _processReading(reading);
      },
      onError: (_) {
        if (_disposed) return;
        _gpsStreamError = 'GPS signal temporarily interrupted.';
        _safeNotify();
      },
    );
  }

  Future<void> _processReading(
    GpsReading reading, {
    bool forceRouteRecalculation = false,
  }) async {
    if (_disposed || _isArrived || _hasTimedOut) return;
    _currentReading = reading;
    _recordTrackDistance(reading);

    final straightLineMeters = locationService.distanceMeters(
      startLat: reading.latitude,
      startLng: reading.longitude,
      endLat: destination.latitude,
      endLng: destination.longitude,
    );

    if (_activeRoute != null) {
      final routeRemaining = RouteGeometry.remainingDistanceAlongPolylineMeters(
        reading.latLng,
        _activeRoute!.polylinePoints,
      );
      _remainingDistanceMeters = routeRemaining;
      if (_activeRoute!.distanceMeters > 0 &&
          _activeRoute!.durationSeconds > 0) {
        final fraction =
            (routeRemaining / _activeRoute!.distanceMeters).clamp(0.0, 1.0);
        _estimatedMinutesRemaining =
            ((_activeRoute!.durationSeconds * fraction) / 60).ceil().clamp(1, 999);
      }
    } else {
      _remainingDistanceMeters = straightLineMeters;
      _estimatedMinutesRemaining = null;
    }

    _safeNotify();

    // Automatic arrival monitoring when player enters the arrival radius.
    if (straightLineMeters <=
        arrivalVerificationService.config.arrivalRadiusMeters) {
      await _evaluateAutomaticArrival(reading);
      if (_isArrived) return;
    } else if (_latestArrivalCheck?.status ==
        ArrivalVerificationStatus.collectingReadings) {
      arrivalVerificationService.reset();
      _latestArrivalCheck = null;
      _safeNotify();
    }

    // Check if initial route or off-route recalculation is needed.
    final needsRoute = forceRouteRecalculation ||
        _activeRoute == null ||
        _isOffRoute(reading.latLng);
    if (needsRoute && _canRecalculateRoute(reading.latLng, forceRouteRecalculation)) {
      await _recalculateRoute(reading.latLng);
    }
  }

  void _recordTrackDistance(GpsReading reading) {
    if (reading.accuracyMeters <= 0 || reading.accuracyMeters > 35.0) return;

    final previous = _lastAcceptedTrackPoint;
    if (previous == null) {
      _lastAcceptedTrackPoint = reading.latLng;
      _acceptedTrackPointsCount = 1;
      return;
    }

    final delta = locationService.distanceMeters(
      startLat: previous.latitude,
      startLng: previous.longitude,
      endLat: reading.latitude,
      endLng: reading.longitude,
    );
    if (delta >= 3.0 && delta <= 500.0) {
      _distanceTravelledMeters += delta;
      _lastAcceptedTrackPoint = reading.latLng;
      _acceptedTrackPointsCount += 1;
    }
  }

  bool _isOffRoute(LatLng point) {
    final route = _activeRoute;
    if (route == null || route.polylinePoints.isEmpty) return false;
    final offRouteDist = RouteGeometry.distanceToPolylineMeters(
      point,
      route.polylinePoints,
    );
    return offRouteDist > offRouteThresholdMeters;
  }

  bool _canRecalculateRoute(LatLng point, bool forced) {
    if (_isCalculatingRoute) return false;
    if (forced) return true;
    final lastTime = _lastRouteRequestAt;
    if (lastTime != null &&
        DateTime.now().difference(lastTime) < routeRecalcCooldown) {
      return false;
    }
    final lastOrigin = _lastRouteOrigin;
    if (lastOrigin != null) {
      final moved = locationService.distanceMeters(
        startLat: lastOrigin.latitude,
        startLng: lastOrigin.longitude,
        endLat: point.latitude,
        endLng: point.longitude,
      );
      if (moved < minMovementForRecalcMeters && _activeRoute != null) {
        return false;
      }
    }
    return true;
  }

  Future<void> _recalculateRoute(LatLng origin) async {
    if (_disposed || _isCalculatingRoute) return;
    _isCalculatingRoute = true;
    _lastRouteRequestAt = DateTime.now();
    _lastRouteOrigin = origin;
    _safeNotify();

    final result = await routingService.calculateRoute(
      origin: origin,
      destination: destinationLatLng,
      travelMode: travelMode,
    );
    if (_disposed) return;

    _isCalculatingRoute = false;
    if (result.isSuccess) {
      _activeRoute = result.route;
      _routeFailureReason = null;
      _routeNotice = null;
      _remainingDistanceMeters = result.route!.distanceMeters;
      _estimatedMinutesRemaining =
          (result.route!.durationSeconds / 60).ceil().clamp(1, 999);
    } else {
      _activeRoute = null;
      _routeFailureReason = result.failureReason;
      _routeNotice = result.message;
      _estimatedMinutesRemaining = null;
      if (_currentReading != null) {
        _remainingDistanceMeters = locationService.distanceMeters(
          startLat: _currentReading!.latitude,
          startLng: _currentReading!.longitude,
          endLat: destination.latitude,
          endLng: destination.longitude,
        );
      }
    }
    _safeNotify();
  }

  Future<void> _evaluateAutomaticArrival(GpsReading reading) async {
    if (_isVerifyingArrival || _isArrived || _disposed) return;
    _isVerifyingArrival = true;
    _safeNotify();

    final check = await arrivalVerificationService.evaluateReading(
      reading: reading,
      destination: destination,
    );
    if (_disposed) return;

    _isVerifyingArrival = false;
    _latestArrivalCheck = check;
    if (check.status == ArrivalVerificationStatus.verified) {
      _completeArrival();
    } else {
      _safeNotify();
    }
  }

  /// Explicit verification invoked by the user (e.g. `VERIFY ARRIVAL` button
  /// or `TRY AGAIN` inside the `LOCATION NOT ACCURATE` dialog).
  Future<ArrivalCheckResult?> verifyArrivalManually() async {
    if (_disposed || _isArrived || _hasTimedOut) return null;

    final access = await _safeCheckAccess(requestPermission: false);
    _accessState = access;
    if (access != LocationAccessState.granted) {
      _safeNotify();
      return null;
    }

    _isVerifyingArrival = true;
    _safeNotify();

    try {
      final reading = await locationService.getCurrentReading();
      if (_disposed) return null;
      _currentReading = reading;

      final check = await arrivalVerificationService.evaluateReading(
        reading: reading,
        destination: destination,
      );
      if (_disposed) return null;

      _isVerifyingArrival = false;
      _latestArrivalCheck = check;
      _remainingDistanceMeters = check.distanceMeters;

      if (check.status == ArrivalVerificationStatus.verified) {
        _completeArrival();
      } else {
        _safeNotify();
      }
      return check;
    } catch (_) {
      if (_disposed) return null;
      _isVerifyingArrival = false;
      _gpsStreamError = 'Unable to read GPS signal right now.';
      _safeNotify();
      return null;
    }
  }

  void _completeArrival() {
    if (_isArrived || _disposed) return;
    _isArrived = true;
    stopTracking();
    _safeNotify();
    onArrivalVerified?.call();
  }

  void _onTimerTick() {
    if (_disposed || _isArrived || _hasTimedOut) return;
    if (timerController.isExpired) {
      _hasTimedOut = true;
      stopTracking();
      _safeNotify();
      onAdventureTimedOut?.call();
    }
  }

  void stopTracking() {
    _positionSub?.cancel();
    _positionSub = null;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    timerController.removeListener(_onTimerTick);
    stopTracking();
    super.dispose();
  }
}
