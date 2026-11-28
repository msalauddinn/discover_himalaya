import 'package:latlong2/latlong.dart';
import '../models/adventure_models.dart';

/// Contract for retrieving revealed destination details.
///
/// Future Integration:
/// Fetch destination metadata from Supabase PostgreSQL and resolve signed or
/// public photo URLs from Supabase Storage buckets.
abstract class DestinationService {
  Future<DestinationData> fetchDestinationByRiddleId(String riddleId);
}

/// Internal mock catalog record pairing a hidden destination with its mock
/// riddle, hints, accepted answer aliases, and eligibility status.
///
/// Kept inside the service layer so destination names and coordinates are
/// never exposed to UI widgets before the riddle is solved.
class DestinationCatalogEntry {
  final DestinationData destination;
  final RiddleData riddle;
  final List<String> hints;
  final Set<String> acceptedAnswers;
  final bool isAvailable;
  final Set<TravelMode> supportedTravelModes;

  const DestinationCatalogEntry({
    required this.destination,
    required this.riddle,
    required this.hints,
    required this.acceptedAnswers,
    this.isAvailable = true,
    this.supportedTravelModes = const {
      TravelMode.walk,
      TravelMode.car,
      TravelMode.motorbike,
    },
  });
}

/// Centralized local mock catalog of Himalayan destinations (Darjeeling hills)
/// used until Supabase destination & riddle Edge Functions are connected.
class MockDestinationCatalog {
  const MockDestinationCatalog._();

  static const DestinationData batasiaLoop = DestinationData(
    id: 'mock_dest_batasia_loop',
    name: 'Batasia Loop',
    region: 'Darjeeling, West Bengal',
    description:
        'A renowned spiral railway loop on the UNESCO Darjeeling Himalayan Railway, encircling a terraced garden and the Gorkha War Memorial. Explorers are rewarded with sweeping 360° vistas of Darjeeling’s misty ridges and Mount Kanchenjunga.',
    imageUrls: [
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/74/BATASIA_LOOP_IN_DARJEELING.jpg/960px-BATASIA_LOOP_IN_DARJEELING.jpg',
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/00/Batasia_Loop_War_Memorial%2C_Darjeeling.jpg/960px-Batasia_Loop_War_Memorial%2C_Darjeeling.jpg',
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/0b/Darjeeling_Toy_Train_at_Batasia_Loop.jpg/960px-Darjeeling_Toy_Train_at_Batasia_Loop.jpg',
    ],
    latitude: 27.0169,
    longitude: 88.2484,
    isMockData: true,
  );

  static const DestinationData ghoomMonastery = DestinationData(
    id: 'mock_dest_ghoom_monastery',
    name: 'Yiga Choeling Monastery',
    region: 'Ghoom, Darjeeling',
    description:
        'Founded in 1850 above the mist-wrapped slopes of Ghoom, this historic Gelugpa monastery houses a towering 15-foot Maitreya Buddha statue and rare Tibetan Buddhist manuscripts.',
    imageUrls: [
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/8/8c/Ghoom_Monastery_Darjeeling.jpg/960px-Ghoom_Monastery_Darjeeling.jpg',
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/4/41/Yiga_Choeling_Monastery.jpg/960px-Yiga_Choeling_Monastery.jpg',
    ],
    latitude: 27.0076,
    longitude: 88.2463,
    isMockData: true,
  );

  static const DestinationData peacePagoda = DestinationData(
    id: 'mock_dest_peace_pagoda',
    name: 'Japanese Peace Pagoda',
    region: 'Jalapahar, Darjeeling',
    description:
        'Perched on the quiet slopes of Jalapahar, this gleaming white stupa stands as a serene monument to unity and offers tranquil views over the Darjeeling valley and snow-capped peaks.',
    imageUrls: [
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/5/55/Peace_Pagoda_Darjeeling.jpg/960px-Peace_Pagoda_Darjeeling.jpg',
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/c/c8/Japanese_Peace_Pagoda_Darjeeling.jpg/960px-Japanese_Peace_Pagoda_Darjeeling.jpg',
    ],
    latitude: 27.0315,
    longitude: 88.2587,
    isMockData: true,
  );

  static const DestinationData tigerHill = DestinationData(
    id: 'mock_dest_tiger_hill',
    name: 'Tiger Hill Sunrise Point',
    region: 'Senchal Ridge, Darjeeling',
    description:
        'Standing at 2,590 meters above sea level, this famed summit viewpoint catches the first golden rays across Kanchenjunga and, on crystal-clear mornings, distant Mount Everest.',
    imageUrls: [
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/f/f1/Kanchenjunga_from_Tiger_Hill.jpg/960px-Kanchenjunga_from_Tiger_Hill.jpg',
    ],
    latitude: 26.9951,
    longitude: 88.2738,
    isMockData: true,
  );

  static const DestinationData closedRidgeTrail = DestinationData(
    id: 'mock_dest_closed_ridge',
    name: 'Closed Forest Ridge',
    region: 'Restricted Sector, Darjeeling',
    description:
        'Temporarily unavailable seasonal ridge segment excluded from active exploration missions.',
    imageUrls: [],
    latitude: 27.0175,
    longitude: 88.2488,
    isMockData: true,
  );

  static const List<DestinationCatalogEntry> entries = [
    DestinationCatalogEntry(
      destination: batasiaLoop,
      riddle: RiddleData(
        id: 'mock_riddle_darjeeling_01',
        regionHint: 'MOCK RIDDLE · NORTH BENGAL HIGHLANDS',
        riddleText:
            'I curl like a ribbon up the hillside steep,\n'
            'Where tiny whistles wake the valley from its sleep.\n'
            'Around a leafy garden my iron tracks bend twice,\n'
            'To salute a towering guardian of eternal ice.\n\n'
            'What landmark awaits you?',
        isMockData: true,
      ),
      hints: [
        'Look toward the historic narrow-gauge railway that winds through the misty hills south of town.',
        'Engineered over a century ago to ease a steep gradient, its tracks spiral around a landscaped garden and a tribute monument.',
        'Its local name means "airy space", and on clear mornings it offers a sweeping panoramic view of Kanchenjunga.',
      ],
      acceptedAnswers: {
        'batasia loop',
        'batasia',
        'the batasia loop',
      },
    ),
    DestinationCatalogEntry(
      destination: ghoomMonastery,
      riddle: RiddleData(
        id: 'mock_riddle_ghoom_02',
        regionHint: 'MOCK RIDDLE · HIGHLAND SANCTUARY',
        riddleText:
            'High above the misty station where prayer wheels softly turn,\n'
            'Butter lamps glow gently while ancient scriptures burnished burn.\n'
            'Built in eighteen-fifty, a giant Future Buddha waits inside,\n'
            'On the quiet ridge where red-robed monks abide.\n\n'
            'What sacred landmark awaits you?',
        isMockData: true,
      ),
      hints: [
        'Follow the ridge just south of the highest railway station in the region.',
        'This Gelugpa Buddhist sanctuary is famed for its 15-foot statue of the Coming Buddha, Maitreya.',
        'Known locally as Yiga Choeling, travelers commonly call it by the name of its misty hill town.',
      ],
      acceptedAnswers: {
        'ghoom monastery',
        'yiga choeling monastery',
        'yiga choeling',
        'ghoom',
      },
    ),
    DestinationCatalogEntry(
      destination: peacePagoda,
      riddle: RiddleData(
        id: 'mock_riddle_pagoda_03',
        regionHint: 'MOCK RIDDLE · JALAPAHAR SLOPES',
        riddleText:
            'Clad in gleaming white against the mountain pine and blue,\n'
            'Four golden avatars keep watch above the mist-filled view.\n'
            'A sacred drum echoes softly along a tranquil hillside crest,\n'
            'Built as a beacon where harmony and silence rest.\n\n'
            'What monument awaits you?',
        isMockData: true,
      ),
      hints: [
        'Seek a serene monument nestled along the quiet slopes of Jalapahar.',
        'Constructed under the guidance of Buddhist monk Nichidatsu Fujii, its white dome shines above the town.',
        'It is one of Darjeeling’s celebrated monuments dedicated to world peace.',
      ],
      acceptedAnswers: {
        'japanese peace pagoda',
        'peace pagoda',
        'peace pagoda darjeeling',
      },
    ),
    DestinationCatalogEntry(
      destination: tigerHill,
      riddle: RiddleData(
        id: 'mock_riddle_tiger_hill_04',
        regionHint: 'MOCK RIDDLE · SENCHAL SUMMIT',
        riddleText:
            'Before the valley wakes, explorers climb my lofty crest,\n'
            'Where icy peaks ignite in gold from east to distant west.\n'
            'Above the Senchal clouds, two mighty giants greet the dawn,\n'
            'As night retreats across the ridges and the stars are gone.\n\n'
            'What famed viewpoint awaits you?',
        isMockData: true,
      ),
      hints: [
        'This summit above 2,500 meters is famous for pre-dawn expeditions.',
        'On clear mornings, visitors spot both Kanchenjunga and the distant peak of Mount Everest.',
        'Named after a striped big cat, it is the highest viewpoint near Ghoom and Senchal.',
      ],
      acceptedAnswers: {
        'tiger hill',
        'tiger hill sunrise point',
      },
    ),
    DestinationCatalogEntry(
      destination: closedRidgeTrail,
      riddle: RiddleData(
        id: 'mock_riddle_closed_99',
        regionHint: 'UNAVAILABLE',
        riddleText: 'Unavailable trail.',
        isMockData: true,
      ),
      hints: [],
      acceptedAnswers: {},
      isAvailable: false,
    ),
  ];

  static DestinationCatalogEntry? findByDestinationId(String destinationId) {
    for (final entry in entries) {
      if (entry.destination.id == destinationId) return entry;
    }
    return null;
  }

  static DestinationCatalogEntry? findByRiddleId(String riddleId) {
    for (final entry in entries) {
      if (entry.riddle.id == riddleId) return entry;
    }
    return null;
  }
}

/// Mock destination repository matching the default mock riddle (`Batasia Loop`).
class MockDestinationService implements DestinationService {
  const MockDestinationService();

  static const DestinationData batasiaLoop = MockDestinationCatalog.batasiaLoop;

  @override
  Future<DestinationData> fetchDestinationByRiddleId(String riddleId) async {
    return MockDestinationCatalog.findByRiddleId(riddleId)?.destination ??
        batasiaLoop;
  }
}

/// Result returned when selecting the next nearby destination.
///
/// Intentionally holds only the opaque [destinationId] so the next destination's
/// name and coordinates remain hidden until the player solves its riddle.
class NextDestinationSelection {
  final String? destinationId;
  final double? distanceMeters;
  final bool isMockData;

  const NextDestinationSelection._({
    this.destinationId,
    this.distanceMeters,
    this.isMockData = true,
  });

  bool get hasDestination => destinationId != null;

  factory NextDestinationSelection.found({
    required String destinationId,
    required double distanceMeters,
    bool isMockData = true,
  }) =>
      NextDestinationSelection._(
        destinationId: destinationId,
        distanceMeters: distanceMeters,
        isMockData: isMockData,
      );

  factory NextDestinationSelection.noneAvailable({bool isMockData = true}) =>
      NextDestinationSelection._(isMockData: isMockData);
}

/// Contract for selecting the next eligible nearby destination.
///
/// Future Integration:
/// Replace with a Supabase Edge Function query using PostGIS `ST_DWithin` /
/// `ST_Distance` that filters completed missions, unavailable landmarks, and
/// travel-mode feasibility server-side without revealing target details.
abstract class NextDestinationService {
  Future<NextDestinationSelection> selectNextDestination({
    required double playerLatitude,
    required double playerLongitude,
    required Set<String> completedDestinationIds,
    String? justCompletedDestinationId,
    double maxDistanceMeters = 50000,
  });
}

/// Deterministic distance-based local mock destination selector.
///
/// Filters out unavailable landmarks, the just-completed destination, any
/// destinations already completed in the player's progression, and destinations
/// beyond [maxDistanceMeters], then selects the nearest eligible destination.
class MockNextDestinationService implements NextDestinationService {
  static const Distance _geodesic = Distance();

  const MockNextDestinationService();

  @override
  Future<NextDestinationSelection> selectNextDestination({
    required double playerLatitude,
    required double playerLongitude,
    required Set<String> completedDestinationIds,
    String? justCompletedDestinationId,
    double maxDistanceMeters = 50000,
  }) async {
    final playerPoint = LatLng(playerLatitude, playerLongitude);

    final candidates = <({DestinationCatalogEntry entry, double distance})>[];
    for (final entry in MockDestinationCatalog.entries) {
      if (!entry.isAvailable) continue;
      final destId = entry.destination.id;
      if (destId == justCompletedDestinationId) continue;
      if (completedDestinationIds.contains(destId)) continue;

      final dist = _geodesic.as(
        LengthUnit.Meter,
        playerPoint,
        LatLng(entry.destination.latitude, entry.destination.longitude),
      );
      if (dist <= maxDistanceMeters) {
        candidates.add((entry: entry, distance: dist));
      }
    }

    if (candidates.isEmpty) {
      return NextDestinationSelection.noneAvailable(isMockData: true);
    }

    candidates.sort((a, b) {
      final byDist = a.distance.compareTo(b.distance);
      if (byDist != 0) return byDist;
      return a.entry.destination.id.compareTo(b.entry.destination.id);
    });

    final nearest = candidates.first;
    return NextDestinationSelection.found(
      destinationId: nearest.entry.destination.id,
      distanceMeters: nearest.distance,
      isMockData: true,
    );
  }
}
