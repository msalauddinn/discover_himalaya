import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/adventure_models.dart';

/// Configurable map tile provider settings.
///
/// Can be overridden via `--dart-define=MAP_TILE_URL=...` when moving to a
/// managed tile server or custom MapTiler/OSM proxy.
class MapTileConfig {
  static const String defaultTileUrlTemplate = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  final String urlTemplate;
  final String userAgentPackageName;

  const MapTileConfig({
    this.urlTemplate = defaultTileUrlTemplate,
    this.userAgentPackageName = 'com.bfrozenx.discover_himalaya',
  });
}

/// Configurable routing provider settings.
///
/// Private API keys must never be committed in Flutter source code. Provide a
/// backend proxy URL (recommended: Supabase Edge Function) or build-time key via
/// `--dart-define`:
/// - `ROUTING_BASE_URL` — Custom/Supabase Edge Function routing endpoint
/// - `ORS_API_KEY` — OpenRouteService token supplied via build environment
class RoutingConfig {
  static const String envRoutingBaseUrl = String.fromEnvironment(
    'ROUTING_BASE_URL',
    defaultValue: '',
  );

  static const String envOrsApiKey = String.fromEnvironment(
    'ORS_API_KEY',
    defaultValue: '',
  );

  final String? customEndpointUrl;
  final String? openRouteServiceApiKey;

  const RoutingConfig({
    String? customEndpointUrl,
    String? openRouteServiceApiKey,
  })  : customEndpointUrl = customEndpointUrl ??
            (envRoutingBaseUrl == '' ? null : envRoutingBaseUrl),
        openRouteServiceApiKey =
            openRouteServiceApiKey ?? (envOrsApiKey == '' ? null : envOrsApiKey);

  bool get isConfigured =>
      (customEndpointUrl != null && customEndpointUrl!.isNotEmpty) ||
      (openRouteServiceApiKey != null && openRouteServiceApiKey!.isNotEmpty);
}

/// Single turn-by-turn navigation instruction returned by a routing provider.
class RouteStepInstruction {
  final String instruction;
  final double distanceMeters;
  final double durationSeconds;

  const RouteStepInstruction({
    required this.instruction,
    required this.distanceMeters,
    required this.durationSeconds,
  });
}

/// Real calculated route returned by a [RoutingService].
class RouteData {
  final List<LatLng> polylinePoints;
  final double distanceMeters;
  final double durationSeconds;
  final List<RouteStepInstruction> steps;
  final DateTime calculatedAt;

  const RouteData({
    required this.polylinePoints,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.steps,
    required this.calculatedAt,
  });

  String get nextInstruction => steps.isNotEmpty
      ? steps.first.instruction
      : 'Continue towards the destination';
}

enum RouteFailureReason {
  providerNotConfigured,
  unsupportedTravelMode,
  networkError,
  noRouteFound,
}

/// Outcome of a route calculation request.
class RouteResult {
  final RouteData? route;
  final RouteFailureReason? failureReason;
  final String? message;

  const RouteResult._({
    this.route,
    this.failureReason,
    this.message,
  });

  bool get isSuccess => route != null;

  factory RouteResult.success(RouteData route) => RouteResult._(route: route);

  factory RouteResult.unavailable({
    required RouteFailureReason reason,
    required String message,
  }) =>
      RouteResult._(
        failureReason: reason,
        message: message,
      );
}

/// Contract for route calculation between two coordinates for a [TravelMode].
abstract class RoutingService {
  Future<RouteResult> calculateRoute({
    required LatLng origin,
    required LatLng destination,
    required TravelMode travelMode,
  });
}

/// Configurable HTTP routing client supporting:
/// 1. A custom backend / Supabase Edge Function routing endpoint (`ROUTING_BASE_URL`)
/// 2. OpenRouteService GeoJSON Directions API (`ORS_API_KEY`)
///
/// Explicitly reports unconfigured providers, unsupported travel modes (such as
/// `motorbike` on standard OpenRouteService profiles), and network failures
/// without fabricating route geometry, ETA, or turn instructions.
class ConfigurableRoutingService implements RoutingService {
  final RoutingConfig config;
  final http.Client _httpClient;

  ConfigurableRoutingService({
    this.config = const RoutingConfig(),
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  @override
  Future<RouteResult> calculateRoute({
    required LatLng origin,
    required LatLng destination,
    required TravelMode travelMode,
  }) async {
    if (!config.isConfigured) {
      return RouteResult.unavailable(
        reason: RouteFailureReason.providerNotConfigured,
        message:
            'Turn-by-turn routing is not configured yet (set ROUTING_BASE_URL or ORS_API_KEY). Live GPS distance to the destination remains active.',
      );
    }

    if (config.customEndpointUrl != null &&
        config.customEndpointUrl!.isNotEmpty) {
      return _fetchFromCustomEndpoint(
        endpointUrl: config.customEndpointUrl!,
        origin: origin,
        destination: destination,
        travelMode: travelMode,
      );
    }

    return _fetchFromOpenRouteService(
      apiKey: config.openRouteServiceApiKey!,
      origin: origin,
      destination: destination,
      travelMode: travelMode,
    );
  }

  Future<RouteResult> _fetchFromCustomEndpoint({
    required String endpointUrl,
    required LatLng origin,
    required LatLng destination,
    required TravelMode travelMode,
  }) async {
    try {
      final response = await _httpClient
          .post(
            Uri.parse(endpointUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'origin': {
                'latitude': origin.latitude,
                'longitude': origin.longitude,
              },
              'destination': {
                'latitude': destination.latitude,
                'longitude': destination.longitude,
              },
              'travelMode': travelMode.name,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 422 || response.statusCode == 400) {
        return RouteResult.unavailable(
          reason: RouteFailureReason.unsupportedTravelMode,
          message:
              '${travelMode.displayName} routing is not supported in this region by the configured provider.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return RouteResult.unavailable(
          reason: RouteFailureReason.networkError,
          message:
              'Routing server returned HTTP ${response.statusCode}. Using live GPS bearing instead.',
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final parsed = _parseGeoJsonDirections(decoded);
      if (parsed == null) {
        return RouteResult.unavailable(
          reason: RouteFailureReason.noRouteFound,
          message: 'No navigable route was found for this location.',
        );
      }
      return RouteResult.success(parsed);
    } on TimeoutException {
      return RouteResult.unavailable(
        reason: RouteFailureReason.networkError,
        message: 'Routing request timed out. Check your connection.',
      );
    } catch (_) {
      return RouteResult.unavailable(
        reason: RouteFailureReason.networkError,
        message: 'Unable to reach the routing service right now.',
      );
    }
  }

  Future<RouteResult> _fetchFromOpenRouteService({
    required String apiKey,
    required LatLng origin,
    required LatLng destination,
    required TravelMode travelMode,
  }) async {
    final profile = switch (travelMode) {
      TravelMode.walk => 'foot-walking',
      TravelMode.car => 'driving-car',
      TravelMode.motorbike => null,
    };

    if (profile == null) {
      return RouteResult.unavailable(
        reason: RouteFailureReason.unsupportedTravelMode,
        message:
            'Motorbike-specific routing is not supported by OpenRouteService in this configuration. Live GPS distance to the destination remains active.',
      );
    }

    final uri = Uri.https(
      'api.openrouteservice.org',
      '/v2/directions/$profile/geojson',
    );

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: {
              'Authorization': apiKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'coordinates': [
                [origin.longitude, origin.latitude],
                [destination.longitude, destination.latitude],
              ],
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return RouteResult.unavailable(
          reason: RouteFailureReason.networkError,
          message:
              'Routing service error (HTTP ${response.statusCode}). Live GPS distance remains active.',
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final parsed = _parseGeoJsonDirections(decoded);
      if (parsed == null) {
        return RouteResult.unavailable(
          reason: RouteFailureReason.noRouteFound,
          message: 'No route found between your location and the destination.',
        );
      }
      return RouteResult.success(parsed);
    } on TimeoutException {
      return RouteResult.unavailable(
        reason: RouteFailureReason.networkError,
        message: 'Routing request timed out. Retrying when signal improves.',
      );
    } catch (_) {
      return RouteResult.unavailable(
        reason: RouteFailureReason.networkError,
        message: 'Network unavailable for route calculation.',
      );
    }
  }

  RouteData? _parseGeoJsonDirections(Map<String, dynamic> json) {
    final features = json['features'];
    if (features is! List || features.isEmpty) return null;

    final firstFeature = features.first;
    if (firstFeature is! Map<String, dynamic>) return null;

    final geometry = firstFeature['geometry'];
    final properties = firstFeature['properties'];
    if (geometry is! Map<String, dynamic> ||
        properties is! Map<String, dynamic>) {
      return null;
    }

    final rawCoords = geometry['coordinates'];
    if (rawCoords is! List || rawCoords.isEmpty) return null;

    final points = <LatLng>[];
    for (final coord in rawCoords) {
      if (coord is List && coord.length >= 2) {
        final lng = (coord[0] as num).toDouble();
        final lat = (coord[1] as num).toDouble();
        points.add(LatLng(lat, lng));
      }
    }
    if (points.isEmpty) return null;

    final summary = properties['summary'];
    double distanceMeters = 0;
    double durationSeconds = 0;
    if (summary is Map<String, dynamic>) {
      distanceMeters = (summary['distance'] as num?)?.toDouble() ?? 0;
      durationSeconds = (summary['duration'] as num?)?.toDouble() ?? 0;
    }

    final steps = <RouteStepInstruction>[];
    final segments = properties['segments'];
    if (segments is List) {
      for (final seg in segments) {
        if (seg is Map<String, dynamic> && seg['steps'] is List) {
          for (final rawStep in seg['steps'] as List) {
            if (rawStep is Map<String, dynamic>) {
              final instruction = rawStep['instruction']?.toString() ?? '';
              if (instruction.isNotEmpty) {
                steps.add(
                  RouteStepInstruction(
                    instruction: instruction,
                    distanceMeters:
                        (rawStep['distance'] as num?)?.toDouble() ?? 0,
                    durationSeconds:
                        (rawStep['duration'] as num?)?.toDouble() ?? 0,
                  ),
                );
              }
            }
          }
        }
      }
    }

    return RouteData(
      polylinePoints: points,
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      steps: steps,
      calculatedAt: DateTime.now(),
    );
  }
}
