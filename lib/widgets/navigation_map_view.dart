import 'dart:math' as math;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../services/location_service.dart';
import '../services/routing_service.dart';
import '../theme/app_colors.dart';

/// Encapsulates interactive OpenStreetMap rendering for [NavigationScreen].
///
/// Renders:
/// - Configurable OpenStreetMap-compatible tile layer
/// - Destination marker & 30m arrival verification zone circle
/// - Active route polyline (when returned by [RoutingService])
/// - Live player GPS marker with optional directional heading cone
class NavigationMapView extends StatefulWidget {
  final MapController mapController;
  final MapTileConfig tileConfig;
  final TileProvider? tileProvider;
  final LatLng destinationPoint;
  final String destinationLabel;
  final double arrivalRadiusMeters;
  final GpsReading? playerReading;
  final List<LatLng> routePoints;
  final bool followPlayer;
  final VoidCallback onUserMapInteraction;
  final VoidCallback onTileError;

  const NavigationMapView({
    super.key,
    required this.mapController,
    required this.destinationPoint,
    required this.destinationLabel,
    required this.arrivalRadiusMeters,
    required this.onUserMapInteraction,
    required this.onTileError,
    this.tileConfig = const MapTileConfig(),
    this.tileProvider,
    this.playerReading,
    this.routePoints = const [],
    this.followPlayer = true,
  });

  @override
  State<NavigationMapView> createState() => _NavigationMapViewState();
}

class _NavigationMapViewState extends State<NavigationMapView> {
  bool _hasFittedInitialBounds = false;
  bool _mapReady = false;

  @override
  void didUpdateWidget(covariant NavigationMapView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!_mapReady) return;

    final newReading = widget.playerReading;
    if (newReading == null) return;

    // Fit both player & destination once upon receiving the first GPS fix.
    if (!_hasFittedInitialBounds) {
      _hasFittedInitialBounds = true;
      fitPlayerAndDestination();
      return;
    }

    // Keep map centered on player when follow mode is active and GPS moved.
    final oldReading = oldWidget.playerReading;
    final moved = oldReading == null ||
        oldReading.latitude != newReading.latitude ||
        oldReading.longitude != newReading.longitude;
    if (widget.followPlayer && moved) {
      final zoom = widget.mapController.camera.zoom;
      widget.mapController.move(
        newReading.latLng,
        zoom < 15.0 ? 16.2 : zoom,
      );
    }
  }

  void fitPlayerAndDestination() {
    if (!_mapReady) return;
    final player = widget.playerReading?.latLng;
    if (player == null) {
      widget.mapController.move(widget.destinationPoint, 15.5);
      return;
    }

    final points = <LatLng>[
      player,
      widget.destinationPoint,
      ...widget.routePoints,
    ];
    final bounds = LatLngBounds.fromPoints(points);
    final isDegenerateBounds =
        (bounds.north - bounds.south).abs() < 1e-5 &&
        (bounds.east - bounds.west).abs() < 1e-5;
    if (isDegenerateBounds) {
      widget.mapController.move(widget.destinationPoint, 17.0);
      return;
    }

    widget.mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(48, 125, 48, 250),
        maxZoom: 17.5,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playerReading = widget.playerReading;

    return FlutterMap(
      mapController: widget.mapController,
      options: MapOptions(
        initialCenter: playerReading?.latLng ?? widget.destinationPoint,
        initialZoom: 15.0,
        minZoom: 4.0,
        maxZoom: 18.5,
        backgroundColor: AppColors.deepForest,
        onMapReady: () {
          _mapReady = true;
          if (widget.playerReading != null && !_hasFittedInitialBounds) {
            _hasFittedInitialBounds = true;
            fitPlayerAndDestination();
          }
        },
        onPositionChanged: (_, hasGesture) {
          if (hasGesture) {
            widget.onUserMapInteraction();
          }
        },
      ),
      children: [
        TileLayer(
          urlTemplate: widget.tileConfig.urlTemplate,
          userAgentPackageName: widget.tileConfig.userAgentPackageName,
          tileProvider: widget.tileProvider,
          errorTileCallback: (_, _, _) => widget.onTileError(),
        ),

        // 30m arrival verification geofence around destination
        CircleLayer(
          circles: [
            CircleMarker(
              point: widget.destinationPoint,
              radius: widget.arrivalRadiusMeters,
              useRadiusInMeter: true,
              color: AppColors.goldenSun.withValues(alpha: 0.16),
              borderColor: AppColors.goldenSun.withValues(alpha: 0.8),
              borderStrokeWidth: 2.0,
            ),
          ],
        ),

        // Calculated route polyline from routing provider
        if (widget.routePoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: widget.routePoints,
                strokeWidth: 5.5,
                color: AppColors.himalayanGreen,
                borderStrokeWidth: 2.0,
                borderColor: AppColors.deepForest,
              ),
            ],
          ),

        // Destination + live player GPS markers
        MarkerLayer(
          markers: [
            Marker(
              point: widget.destinationPoint,
              width: 48,
              height: 48,
              alignment: Alignment.topCenter,
              child: const _DestinationMarkerPin(),
            ),
            if (playerReading != null)
              Marker(
                point: playerReading.latLng,
                width: 56,
                height: 56,
                child: _PlayerPositionMarker(
                  headingDegrees: playerReading.headingDegrees,
                ),
              ),
          ],
        ),

        // Required OpenStreetMap attribution
        const SimpleAttributionWidget(
          source: Text('OpenStreetMap contributors'),
          backgroundColor: Color(0xCC0B1118),
        ),
      ],
    );
  }
}

class _DestinationMarkerPin extends StatelessWidget {
  const _DestinationMarkerPin();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.goldenSun,
            border: Border.all(color: AppColors.deepForest, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.goldenSun.withValues(alpha: 0.45),
                blurRadius: 12,
              ),
            ],
          ),
          child: const Icon(
            Icons.flag_rounded,
            size: 19,
            color: AppColors.deepForest,
          ),
        ),
      ],
    );
  }
}

class _PlayerPositionMarker extends StatelessWidget {
  final double? headingDegrees;

  const _PlayerPositionMarker({this.headingDegrees});

  @override
  Widget build(BuildContext context) {
    final hasHeading =
        headingDegrees != null && !headingDegrees!.isNaN && headingDegrees! >= 0;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer accuracy/presence halo
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.mistySage.withValues(alpha: 0.22),
          ),
        ),

        // Directional heading arrow when heading data is available
        if (hasHeading)
          Transform.rotate(
            angle: headingDegrees! * math.pi / 180.0,
            child: Align(
              alignment: Alignment.topCenter,
              child: Icon(
                Icons.navigation_rounded,
                size: 20,
                color: AppColors.himalayanGreen,
              ),
            ),
          ),

        // Core player dot
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.mistySage,
            border: Border.all(color: AppColors.deepForest, width: 3),
            boxShadow: [
              BoxShadow(
                color: AppColors.mistySage.withValues(alpha: 0.55),
                blurRadius: 10,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
