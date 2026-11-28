import 'dart:async';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Current state of location permissions and device location services.
enum LocationAccessState {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

/// Lightweight GPS reading decoupled from platform-specific plugin internals.
class GpsReading {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final double? headingDegrees;
  final DateTime timestamp;

  const GpsReading({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.timestamp,
    this.headingDegrees,
  });

  LatLng get latLng => LatLng(latitude, longitude);

  bool get hasValidHeading =>
      headingDegrees != null &&
      !headingDegrees!.isNaN &&
      headingDegrees! >= 0;

  factory GpsReading.fromPosition(Position position) {
    final heading = position.heading;
    return GpsReading(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      headingDegrees: heading >= 0 ? heading : null,
      timestamp: position.timestamp,
    );
  }
}

/// Contract for GPS location access, live tracking, and distance geometry.
abstract class LocationService {
  Future<LocationAccessState> checkAccess({bool requestPermission = false});

  Future<GpsReading> getCurrentReading();

  Stream<GpsReading> watchReadings({
    LocationAccuracy accuracy = LocationAccuracy.bestForNavigation,
    int distanceFilterMeters = 5,
  });

  double distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  });

  Future<bool> openLocationSettings();

  Future<bool> openAppSettings();
}

/// Geolocator-backed implementation of [LocationService].
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationAccessState> checkAccess({
    bool requestPermission = false,
  }) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessState.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && requestPermission) {
      permission = await Geolocator.requestPermission();
    }

    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse =>
        LocationAccessState.granted,
      LocationPermission.deniedForever => LocationAccessState.deniedForever,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine =>
        LocationAccessState.denied,
    };
  }

  @override
  Future<GpsReading> getCurrentReading() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return GpsReading.fromPosition(position);
  }

  @override
  Stream<GpsReading> watchReadings({
    LocationAccuracy accuracy = LocationAccuracy.bestForNavigation,
    int distanceFilterMeters = 5,
  }) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilterMeters,
      ),
    ).map(GpsReading.fromPosition);
  }

  @override
  double distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

/// Geometry utilities for live route progress and off-route detection.
class RouteGeometry {
  const RouteGeometry._();

  static const Distance _geodesic = Distance();

  /// Returns the shortest distance in meters from [point] to any segment of [polyline].
  static double distanceToPolylineMeters(
    LatLng point,
    List<LatLng> polyline,
  ) {
    if (polyline.isEmpty) return double.infinity;
    if (polyline.length == 1) {
      return _geodesic.as(LengthUnit.Meter, point, polyline.first);
    }

    double minDistance = double.infinity;
    for (int i = 0; i < polyline.length - 1; i++) {
      final d = _distancePointToSegmentMeters(
        point,
        polyline[i],
        polyline[i + 1],
      );
      if (d < minDistance) {
        minDistance = d;
      }
    }
    return minDistance;
  }

  /// Estimates remaining distance along [polyline] from the closest vertex to
  /// the final vertex, plus the perpendicular offset to that vertex.
  static double remainingDistanceAlongPolylineMeters(
    LatLng point,
    List<LatLng> polyline,
  ) {
    if (polyline.isEmpty) return 0;
    if (polyline.length == 1) {
      return _geodesic.as(LengthUnit.Meter, point, polyline.first);
    }

    int closestIndex = 0;
    double minDist = double.infinity;
    for (int i = 0; i < polyline.length; i++) {
      final d = _geodesic.as(LengthUnit.Meter, point, polyline[i]);
      if (d < minDist) {
        minDist = d;
        closestIndex = i;
      }
    }

    double remaining = minDist;
    for (int i = closestIndex; i < polyline.length - 1; i++) {
      remaining += _geodesic.as(LengthUnit.Meter, polyline[i], polyline[i + 1]);
    }
    return remaining;
  }

  static double _distancePointToSegmentMeters(
    LatLng p,
    LatLng a,
    LatLng b,
  ) {
    // Local equirectangular projection around segment midpoint (accurate for short trail segments).
    final latRad = ((a.latitude + b.latitude) / 2) * math.pi / 180.0;
    final metersPerDegLat = 111320.0;
    final metersPerDegLng = 111320.0 * math.cos(latRad);

    final ax = (a.longitude - p.longitude) * metersPerDegLng;
    final ay = (a.latitude - p.latitude) * metersPerDegLat;
    final bx = (b.longitude - p.longitude) * metersPerDegLng;
    final by = (b.latitude - p.latitude) * metersPerDegLat;

    final dx = bx - ax;
    final dy = by - ay;
    final lenSq = dx * dx + dy * dy;
    if (lenSq == 0) {
      return math.sqrt(ax * ax + ay * ay);
    }

    final t = (-(ax * dx + ay * dy) / lenSq).clamp(0.0, 1.0);
    final projX = ax + t * dx;
    final projY = ay + t * dy;
    return math.sqrt(projX * projX + projY * projY);
  }
}
