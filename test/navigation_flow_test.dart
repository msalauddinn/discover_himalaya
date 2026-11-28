import 'dart:async';
import 'dart:convert';
import 'package:discover_himalaya/main.dart';
import 'package:discover_himalaya/models/adventure_models.dart';
import 'package:discover_himalaya/screens/mission_complete_screen.dart';
import 'package:discover_himalaya/screens/navigation_screen.dart';
import 'package:discover_himalaya/screens/player_dashboard.dart';
import 'package:discover_himalaya/services/adventure_timer_controller.dart';
import 'package:discover_himalaya/services/arrival_verification_service.dart';
import 'package:discover_himalaya/services/destination_service.dart';
import 'package:discover_himalaya/services/location_service.dart';
import 'package:discover_himalaya/services/routing_service.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

class _TestTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

class _FakeLocationService implements LocationService {
  LocationAccessState accessState;
  GpsReading currentReading;
  final StreamController<GpsReading> _streamController =
      StreamController<GpsReading>.broadcast();

  _FakeLocationService({
    required this.accessState,
    required this.currentReading,
  });

  bool openedLocationSettings = false;
  bool openedAppSettings = false;
  int checkAccessCalls = 0;

  void emitReading(GpsReading reading) {
    currentReading = reading;
    _streamController.add(reading);
  }

  void dispose() {
    _streamController.close();
  }

  @override
  Future<LocationAccessState> checkAccess({
    bool requestPermission = false,
  }) async {
    checkAccessCalls += 1;
    return accessState;
  }

  @override
  Future<GpsReading> getCurrentReading() async => currentReading;

  @override
  Stream<GpsReading> watchReadings({
    LocationAccuracy accuracy = LocationAccuracy.bestForNavigation,
    int distanceFilterMeters = 5,
  }) =>
      _streamController.stream;

  @override
  double distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    const geodesic = Distance();
    return geodesic.as(
      LengthUnit.Meter,
      LatLng(startLat, startLng),
      LatLng(endLat, endLng),
    );
  }

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings = true;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }
}

class _FakeRoutingService implements RoutingService {
  final RouteResult Function(LatLng origin, LatLng dest, TravelMode mode)
      handler;
  int callCount = 0;

  _FakeRoutingService(this.handler);

  @override
  Future<RouteResult> calculateRoute({
    required LatLng origin,
    required LatLng destination,
    required TravelMode travelMode,
  }) async {
    callCount += 1;
    return handler(origin, destination, travelMode);
  }
}

void main() {
  const destination = MockDestinationService.batasiaLoop;

  // Coordinates ~350m away from Batasia Loop (27.0169, 88.2484)
  final farReading = GpsReading(
    latitude: 27.0138,
    longitude: 88.2484,
    accuracyMeters: 8.0,
    headingDegrees: 15.0,
    timestamp: DateTime(2026, 1, 1, 10, 0),
  );

  // Coordinates ~10m away from Batasia Loop with accurate GPS
  final arrivedReading = GpsReading(
    latitude: 27.01699,
    longitude: 88.2484,
    accuracyMeters: 6.0,
    headingDegrees: 0.0,
    timestamp: DateTime(2026, 1, 1, 10, 5),
  );

  // Coordinates inside radius but poor horizontal GPS accuracy (> 25m)
  final inaccurateReading = GpsReading(
    latitude: 27.01699,
    longitude: 88.2484,
    accuracyMeters: 48.0,
    timestamp: DateTime(2026, 1, 1, 10, 6),
  );

  Widget buildNavigationHarness({
    required PlayerStore store,
    required AdventureTimerController timerController,
    required LocationService locationService,
    required RoutingService routingService,
    TravelMode travelMode = TravelMode.walk,
  }) {
    return PlayerScope(
      notifier: store,
      child: MaterialApp(
        initialRoute: '/nav',
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => const PlayerDashboard(),
        ),
        onGenerateInitialRoutes: (_) => [
          MaterialPageRoute<void>(
            builder: (_) => const PlayerDashboard(),
          ),
          MaterialPageRoute<void>(
            builder: (_) => NavigationScreen(
              destination: destination,
              adventurePace: AdventurePace.wanderer,
              travelMode: travelMode,
              timerController: timerController,
              locationService: locationService,
              routingService: routingService,
              tileProvider: _TestTileProvider(),
            ),
          ),
        ],
      ),
    );
  }

  group('LocalGpsArrivalVerificationService unit tests', () {
    test('returns tooFar when outside 30m radius', () async {
      final locationSvc = _FakeLocationService(
        accessState: LocationAccessState.granted,
        currentReading: farReading,
      );
      addTearDown(locationSvc.dispose);

      final service = LocalGpsArrivalVerificationService(
        locationService: locationSvc,
      );

      final result = await service.evaluateReading(
        reading: farReading,
        destination: destination,
      );
      expect(result.status, ArrivalVerificationStatus.tooFar);
      expect(result.distanceMeters, greaterThan(30));
    });

    test('returns inaccurateSignal when accuracy exceeds 25m', () async {
      final locationSvc = _FakeLocationService(
        accessState: LocationAccessState.granted,
        currentReading: inaccurateReading,
      );
      addTearDown(locationSvc.dispose);

      final service = LocalGpsArrivalVerificationService(
        locationService: locationSvc,
      );

      final result = await service.evaluateReading(
        reading: inaccurateReading,
        destination: destination,
      );
      expect(result.status, ArrivalVerificationStatus.inaccurateSignal);
    });

    test('requires consecutive accurate readings inside 30m and resets on poor reading',
        () async {
      final locationSvc = _FakeLocationService(
        accessState: LocationAccessState.granted,
        currentReading: arrivedReading,
      );
      addTearDown(locationSvc.dispose);

      final service = LocalGpsArrivalVerificationService(
        locationService: locationSvc,
      );

      final first = await service.evaluateReading(
        reading: arrivedReading,
        destination: destination,
      );
      expect(first.status, ArrivalVerificationStatus.collectingReadings);
      expect(first.acceptableReadingsCount, 1);

      // Interrupted by inaccurate reading resets streak.
      final bad = await service.evaluateReading(
        reading: inaccurateReading,
        destination: destination,
      );
      expect(bad.status, ArrivalVerificationStatus.inaccurateSignal);

      final secondFirst = await service.evaluateReading(
        reading: arrivedReading,
        destination: destination,
      );
      expect(secondFirst.status, ArrivalVerificationStatus.collectingReadings);
      expect(secondFirst.acceptableReadingsCount, 1);

      final verified = await service.evaluateReading(
        reading: arrivedReading,
        destination: destination,
      );
      expect(verified.status, ArrivalVerificationStatus.verified);
      expect(verified.acceptableReadingsCount, 2);
    });
  });

  group('ConfigurableRoutingService unit tests', () {
    test('reports providerNotConfigured when no routing config is provided',
        () async {
      final service = ConfigurableRoutingService(
        config: const RoutingConfig(),
      );
      final result = await service.calculateRoute(
        origin: farReading.latLng,
        destination: LatLng(destination.latitude, destination.longitude),
        travelMode: TravelMode.walk,
      );
      expect(result.isSuccess, isFalse);
      expect(
        result.failureReason,
        RouteFailureReason.providerNotConfigured,
      );
    });

    test('explicitly reports unsupportedTravelMode for motorbike on ORS',
        () async {
      final service = ConfigurableRoutingService(
        config: const RoutingConfig(openRouteServiceApiKey: 'test-key'),
      );
      final result = await service.calculateRoute(
        origin: farReading.latLng,
        destination: LatLng(destination.latitude, destination.longitude),
        travelMode: TravelMode.motorbike,
      );
      expect(result.isSuccess, isFalse);
      expect(
        result.failureReason,
        RouteFailureReason.unsupportedTravelMode,
      );
    });

    test('parses valid ORS GeoJSON directions payload', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/v2/directions/foot-walking/geojson');
        return http.Response(
          jsonEncode({
            'features': [
              {
                'geometry': {
                  'coordinates': [
                    [88.2484, 27.0138],
                    [88.2484, 27.0155],
                    [88.2484, 27.0169],
                  ],
                },
                'properties': {
                  'summary': {'distance': 360.0, 'duration': 260.0},
                  'segments': [
                    {
                      'steps': [
                        {
                          'instruction': 'Head north on Hill Cart Rd',
                          'distance': 360.0,
                          'duration': 260.0,
                        },
                      ],
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = ConfigurableRoutingService(
        config: const RoutingConfig(openRouteServiceApiKey: 'test-key'),
        httpClient: mockClient,
      );
      final result = await service.calculateRoute(
        origin: farReading.latLng,
        destination: LatLng(destination.latitude, destination.longitude),
        travelMode: TravelMode.walk,
      );

      expect(result.isSuccess, isTrue);
      expect(result.route!.polylinePoints.length, 3);
      expect(result.route!.distanceMeters, 360.0);
      expect(result.route!.nextInstruction, 'Head north on Hill Cart Rd');
    });
  });

  group('NavigationScreen widget tests', () {
    testWidgets(
      'displays live route, handles Case A (too far), Case B (inaccurate), and verified arrival to MissionCompleteScreen without awarding XP',
      (tester) async {
        final store = PlayerStore();
        final initialXp = store.profile.currentXp;
        final timerController = AdventureTimerController()
          ..restoreFromServerDeadline(
            deadline: DateTime.now().add(const Duration(minutes: 45)),
            totalDuration: const Duration(minutes: 45),
          );
        addTearDown(timerController.dispose);

        final locationSvc = _FakeLocationService(
          accessState: LocationAccessState.granted,
          currentReading: farReading,
        );
        addTearDown(locationSvc.dispose);

        final routingSvc = _FakeRoutingService((origin, dest, mode) {
          return RouteResult.success(
            RouteData(
              polylinePoints: [origin, dest],
              distanceMeters: 350,
              durationSeconds: 300,
              steps: const [
                RouteStepInstruction(
                  instruction: 'Turn right onto Hill Cart Rd',
                  distanceMeters: 350,
                  durationSeconds: 300,
                ),
              ],
              calculatedAt: DateTime(2026, 1, 1),
            ),
          );
        });

        await tester.pumpWidget(
          buildNavigationHarness(
            store: store,
            timerController: timerController,
            locationService: locationSvc,
            routingService: routingSvc,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(NavigationScreen), findsOneWidget);
        expect(find.text('NAVIGATING TO'), findsOneWidget);
        expect(find.text('Batasia Loop'), findsOneWidget);
        expect(
          find.text('NEXT: Turn right onto Hill Cart Rd'),
          findsOneWidget,
        );
        expect(find.text('DISTANCE REMAINING'), findsOneWidget);
        expect(find.text('ESTIMATED TIME'), findsOneWidget);
        expect(find.text('5 min'), findsOneWidget);

        // Timer continues seamlessly (not reset).
        expect(find.textContaining('4'), findsAtLeastNWidgets(1));

        // Case A: player taps VERIFY ARRIVAL while >30m away.
        await tester.tap(find.text('VERIFY ARRIVAL'));
        await tester.pump();
        expect(
          find.textContaining("You're not at the destination yet. Keep exploring!"),
          findsOneWidget,
        );

        // Case B: player inside zone but GPS accuracy is poor (> 25m).
        locationSvc.currentReading = inaccurateReading;
        await tester.tap(find.text('VERIFY ARRIVAL'));
        await tester.pumpAndSettle();
        expect(find.text('LOCATION NOT ACCURATE'), findsOneWidget);
        expect(find.text('TRY AGAIN'), findsOneWidget);
        expect(find.text('CANCEL'), findsOneWidget);

        await tester.tap(find.text('CANCEL'));
        await tester.pumpAndSettle();

        // XP must NOT be awarded prematurely before GPS arrival verification.
        expect(store.profile.currentXp, initialXp);

        // Successful consecutive accurate GPS fixes within 30m -> MissionCompleteScreen.
        locationSvc.emitReading(arrivedReading);
        await tester.pump();
        locationSvc.emitReading(arrivedReading);
        await tester.pumpAndSettle();

        expect(find.byType(MissionCompleteScreen), findsOneWidget);
        expect(find.text('MISSION COMPLETED!'), findsOneWidget);
        expect(find.text('GPS ARRIVAL VERIFIED'), findsOneWidget);
        // XP IS awarded once after verified arrival.
        expect(store.profile.currentXp, greaterThan(initialXp));

        await tester.ensureVisible(find.text('RETURN HOME'));
        await tester.tap(find.text('RETURN HOME'));
        await tester.pumpAndSettle();

        expect(find.byType(PlayerDashboard), findsOneWidget);
        expect(find.byType(NavigationScreen), findsNothing);
      },
    );

    testWidgets(
      'handles Case C (permission denied) and Case D (GPS off) cleanly without repeated popups',
      (tester) async {
        final store = PlayerStore();
        final timerController = AdventureTimerController()
          ..restoreFromServerDeadline(
            deadline: DateTime.now().add(const Duration(minutes: 45)),
            totalDuration: const Duration(minutes: 45),
          );
        addTearDown(timerController.dispose);

        final locationSvc = _FakeLocationService(
          accessState: LocationAccessState.denied,
          currentReading: farReading,
        );
        addTearDown(locationSvc.dispose);

        final routingSvc = _FakeRoutingService(
          (_, _, _) => RouteResult.unavailable(
            reason: RouteFailureReason.providerNotConfigured,
            message: 'Unconfigured',
          ),
        );

        await tester.pumpWidget(
          buildNavigationHarness(
            store: store,
            timerController: timerController,
            locationService: locationSvc,
            routingService: routingSvc,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('LOCATION PERMISSION REQUIRED'), findsOneWidget);
        expect(find.text('GRANT PERMISSION'), findsOneWidget);
        // Should only request permission once during initial load.
        expect(locationSvc.checkAccessCalls, 1);

        // Switch to GPS disabled (Case D) and test re-checking via GRANT PERMISSION.
        locationSvc.accessState = LocationAccessState.serviceDisabled;
        await tester.tap(find.text('GRANT PERMISSION'));
        await tester.pumpAndSettle();

        expect(find.text('GPS UNAVAILABLE'), findsOneWidget);
        expect(find.text('ENABLE LOCATION'), findsOneWidget);

        await tester.tap(find.text('ENABLE LOCATION'));
        await tester.pump();
        expect(locationSvc.openedLocationSettings, isTrue);
      },
    );

    testWidgets(
      'QUIT ADVENTURE confirmation dialog resumes on CONTINUE ADVENTURE and pops to root PlayerDashboard on QUIT ADVENTURE',
      (tester) async {
        final store = PlayerStore();
        final timerController = AdventureTimerController()
          ..restoreFromServerDeadline(
            deadline: DateTime.now().add(const Duration(minutes: 45)),
            totalDuration: const Duration(minutes: 45),
          );
        addTearDown(timerController.dispose);

        final locationSvc = _FakeLocationService(
          accessState: LocationAccessState.granted,
          currentReading: farReading,
        );
        addTearDown(locationSvc.dispose);

        final routingSvc = _FakeRoutingService(
          (_, _, _) => RouteResult.unavailable(
            reason: RouteFailureReason.unsupportedTravelMode,
            message: 'Motorbike unsupported',
          ),
        );

        await tester.pumpWidget(
          buildNavigationHarness(
            store: store,
            timerController: timerController,
            locationService: locationSvc,
            routingService: routingSvc,
            travelMode: TravelMode.motorbike,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Motorbike unsupported'), findsOneWidget);

        await tester.tap(find.text('QUIT'));
        await tester.pumpAndSettle();

        expect(find.text('QUIT ADVENTURE?'), findsOneWidget);
        expect(find.text('CONTINUE ADVENTURE'), findsOneWidget);
        expect(find.text('QUIT ADVENTURE'), findsOneWidget);

        await tester.tap(find.text('CONTINUE ADVENTURE'));
        await tester.pumpAndSettle();
        expect(find.byType(NavigationScreen), findsOneWidget);

        await tester.tap(find.text('QUIT'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('QUIT ADVENTURE'));
        await tester.pumpAndSettle();

        expect(find.byType(PlayerDashboard), findsOneWidget);
        expect(find.byType(NavigationScreen), findsNothing);
      },
    );

    testWidgets(
      'displays TIME IS UP dialog when adventure countdown expires',
      (tester) async {
        final store = PlayerStore();
        final timerController = AdventureTimerController()
          ..restoreFromServerDeadline(
            deadline: DateTime.now().add(const Duration(milliseconds: 250)),
            totalDuration: const Duration(seconds: 30),
          );
        addTearDown(timerController.dispose);

        final locationSvc = _FakeLocationService(
          accessState: LocationAccessState.granted,
          currentReading: farReading,
        );
        addTearDown(locationSvc.dispose);

        final routingSvc = _FakeRoutingService(
          (_, _, _) => RouteResult.unavailable(
            reason: RouteFailureReason.providerNotConfigured,
            message: 'Unconfigured',
          ),
        );

        await tester.pumpWidget(
          buildNavigationHarness(
            store: store,
            timerController: timerController,
            locationService: locationSvc,
            routingService: routingSvc,
          ),
        );
        await tester.pump();

        // Wait real wall clock past the 250ms deadline, then tick the 250ms periodic timer.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 350)),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        expect(find.text("TIME'S UP!"), findsOneWidget);
        await tester.tap(find.text('RETURN HOME'));
        await tester.pumpAndSettle();

        expect(find.byType(PlayerDashboard), findsOneWidget);
        expect(find.byType(NavigationScreen), findsNothing);
      },
    );
  });
}
