import '../models/adventure_models.dart';
import 'location_service.dart';

/// Outcome status of a GPS arrival verification attempt.
enum ArrivalVerificationStatus {
  /// Verified by sufficient consecutive accurate GPS fixes within radius.
  verified,

  /// Player is within radius and GPS accuracy is acceptable, collecting more fixes.
  collectingReadings,

  /// Player is outside the configured arrival radius.
  tooFar,

  /// GPS horizontal accuracy is worse than [ArrivalVerificationConfig.maxAcceptableAccuracyMeters].
  inaccurateSignal,
}

class ArrivalVerificationConfig {
  /// Default verification geofence radius (~30 meters).
  final double arrivalRadiusMeters;

  /// Maximum acceptable horizontal GPS error in meters.
  final double maxAcceptableAccuracyMeters;

  /// Number of consecutive reliable readings inside radius required to confirm arrival.
  final int requiredConsecutiveReadings;

  const ArrivalVerificationConfig({
    this.arrivalRadiusMeters = 30.0,
    this.maxAcceptableAccuracyMeters = 25.0,
    this.requiredConsecutiveReadings = 2,
  });
}

class ArrivalCheckResult {
  final ArrivalVerificationStatus status;
  final double distanceMeters;
  final double accuracyMeters;
  final int acceptableReadingsCount;
  final int requiredReadingsCount;

  const ArrivalCheckResult({
    required this.status,
    required this.distanceMeters,
    required this.accuracyMeters,
    required this.acceptableReadingsCount,
    required this.requiredReadingsCount,
  });
}

/// Contract for arrival verification so local GPS checks can later be moved
/// to an authoritative Supabase Edge Function before awarding XP.
abstract class ArrivalVerificationService {
  ArrivalVerificationConfig get config;

  void reset();

  Future<ArrivalCheckResult> evaluateReading({
    required GpsReading reading,
    required DestinationData destination,
  });
}

/// Client-side GPS verification requiring both radius compliance (`<= 30m`),
/// reliable horizontal accuracy (`<= 25m`), and multiple consecutive fixes
/// before confirming arrival.
class LocalGpsArrivalVerificationService implements ArrivalVerificationService {
  @override
  final ArrivalVerificationConfig config;

  final LocationService locationService;
  int _consecutiveAcceptableCount = 0;

  LocalGpsArrivalVerificationService({
    this.config = const ArrivalVerificationConfig(),
    this.locationService = const GeolocatorLocationService(),
  });

  @override
  void reset() {
    _consecutiveAcceptableCount = 0;
  }

  @override
  Future<ArrivalCheckResult> evaluateReading({
    required GpsReading reading,
    required DestinationData destination,
  }) async {
    final distance = locationService.distanceMeters(
      startLat: reading.latitude,
      startLng: reading.longitude,
      endLat: destination.latitude,
      endLng: destination.longitude,
    );

    final accuracyValid = reading.accuracyMeters > 0 &&
        reading.accuracyMeters <= config.maxAcceptableAccuracyMeters;

    if (!accuracyValid) {
      _consecutiveAcceptableCount = 0;
      return ArrivalCheckResult(
        status: ArrivalVerificationStatus.inaccurateSignal,
        distanceMeters: distance,
        accuracyMeters: reading.accuracyMeters,
        acceptableReadingsCount: 0,
        requiredReadingsCount: config.requiredConsecutiveReadings,
      );
    }

    if (distance > config.arrivalRadiusMeters) {
      _consecutiveAcceptableCount = 0;
      return ArrivalCheckResult(
        status: ArrivalVerificationStatus.tooFar,
        distanceMeters: distance,
        accuracyMeters: reading.accuracyMeters,
        acceptableReadingsCount: 0,
        requiredReadingsCount: config.requiredConsecutiveReadings,
      );
    }

    _consecutiveAcceptableCount += 1;
    final confirmed =
        _consecutiveAcceptableCount >= config.requiredConsecutiveReadings;

    return ArrivalCheckResult(
      status: confirmed
          ? ArrivalVerificationStatus.verified
          : ArrivalVerificationStatus.collectingReadings,
      distanceMeters: distance,
      accuracyMeters: reading.accuracyMeters,
      acceptableReadingsCount: _consecutiveAcceptableCount,
      requiredReadingsCount: config.requiredConsecutiveReadings,
    );
  }
}
