import '../models/adventure_models.dart';

/// Contract for retrieving the current adventure's riddle.
///
/// Future Integration:
/// Implement with a Supabase Edge Function client that fetches verified
/// destination data from PostgreSQL and invokes Gemini AI server-side.
abstract class RiddleService {
  Future<RiddleData> fetchRiddle({
    required AdventurePace pace,
    required TravelMode travelMode,
  });
}

/// Contract for requesting progressive hints (up to 3 per adventure).
///
/// Future Integration:
/// Implement with a Supabase Edge Function that calls Gemini AI using the
/// active adventure ID and tracks hint usage in PostgreSQL.
abstract class HintService {
  static const int maxHints = 3;

  Future<HintItem> requestHint({
    required String riddleId,
    required int hintNumber,
  });
}

/// Contract for validating the player's submitted riddle answer.
///
/// Future Integration:
/// Implement with a Supabase Edge Function that evaluates the player's answer
/// against the verified destination via Gemini AI without ever sending the
/// secret answer or destination coordinates to the Flutter client before solve.
abstract class AnswerValidationService {
  Future<AnswerValidationResult> validateAnswer({
    required String riddleId,
    required String submittedAnswer,
  });
}

// ============================================================================
// MOCK IMPLEMENTATIONS (Local development & UI verification only)
// ============================================================================

/// Local mock implementation of [RiddleService].
///
/// Provides a static mock highland riddle (not AI-generated) and intentionally
/// omits any destination name, coordinates, or answer from the displayed text.
class MockRiddleService implements RiddleService {
  const MockRiddleService();

  @override
  Future<RiddleData> fetchRiddle({
    required AdventurePace pace,
    required TravelMode travelMode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return const RiddleData(
      id: 'mock_riddle_darjeeling_01',
      regionHint: 'MOCK RIDDLE · NORTH BENGAL HIGHLANDS',
      riddleText:
          'I curl like a ribbon up the hillside steep,\n'
          'Where tiny whistles wake the valley from its sleep.\n'
          'Around a leafy garden my iron tracks bend twice,\n'
          'To salute a towering guardian of eternal ice.\n\n'
          'What landmark awaits you?',
      isMockData: true,
    );
  }
}

/// Local mock implementation of [HintService].
///
/// Returns three predefined progressive hints from subtle to more revealing
/// without giving away the answer directly.
class MockHintService implements HintService {
  const MockHintService();

  static const List<String> _predefinedHints = [
    'Look toward the historic narrow-gauge railway that winds through the misty hills south of town.',
    'Engineered over a century ago to ease a steep gradient, its tracks spiral around a landscaped garden and a tribute monument.',
    'Its local name means "airy space", and on clear mornings it offers a sweeping panoramic view of Kanchenjunga.',
  ];

  @override
  Future<HintItem> requestHint({
    required String riddleId,
    required int hintNumber,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final index = (hintNumber - 1).clamp(0, _predefinedHints.length - 1);
    return HintItem(
      number: hintNumber,
      text: _predefinedHints[index],
    );
  }
}

/// Clearly isolated mock implementation of [AnswerValidationService].
///
/// In the production Supabase-connected architecture, answer comparison is
/// performed exclusively on the backend Edge Function and no answer strings
/// exist in Flutter client code.
class MockAnswerValidationService implements AnswerValidationService {
  const MockAnswerValidationService();

  static const Set<String> _mockAcceptedAnswers = {
    'batasia loop',
    'batasia',
    'the batasia loop',
  };

  @override
  Future<AnswerValidationResult> validateAnswer({
    required String riddleId,
    required String submittedAnswer,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final normalized = submittedAnswer
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
    return AnswerValidationResult(
      isCorrect: _mockAcceptedAnswers.contains(normalized),
    );
  }
}
