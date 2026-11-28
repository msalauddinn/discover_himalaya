import '../models/adventure_models.dart';
import 'destination_service.dart';

/// Contract for retrieving the current adventure's riddle.
///
/// Future Integration:
/// Implement with a Supabase Edge Function client that fetches verified
/// destination data from PostgreSQL and invokes Gemini AI server-side.
abstract class RiddleService {
  Future<RiddleData> fetchRiddle({
    required AdventurePace pace,
    required TravelMode travelMode,
    String? targetDestinationId,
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
/// Looks up a predefined mock riddle for [targetDestinationId] (defaulting to
/// `Batasia Loop` for the initial mission) and intentionally omits destination
/// names, coordinates, or answers from the returned [RiddleData].
class MockRiddleService implements RiddleService {
  const MockRiddleService();

  @override
  Future<RiddleData> fetchRiddle({
    required AdventurePace pace,
    required TravelMode travelMode,
    String? targetDestinationId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final entry = targetDestinationId != null
        ? MockDestinationCatalog.findByDestinationId(targetDestinationId)
        : null;
    return entry?.riddle ?? MockDestinationCatalog.entries.first.riddle;
  }
}

/// Local mock implementation of [HintService].
///
/// Returns three predefined progressive hints matching [riddleId] from subtle
/// to more revealing without giving away the answer directly.
class MockHintService implements HintService {
  const MockHintService();

  @override
  Future<HintItem> requestHint({
    required String riddleId,
    required int hintNumber,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final entry = MockDestinationCatalog.findByRiddleId(riddleId) ??
        MockDestinationCatalog.entries.first;
    final hints = entry.hints.isNotEmpty
        ? entry.hints
        : MockDestinationCatalog.entries.first.hints;
    final index = (hintNumber - 1).clamp(0, hints.length - 1);
    return HintItem(
      number: hintNumber,
      text: hints[index],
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

  @override
  Future<AnswerValidationResult> validateAnswer({
    required String riddleId,
    required String submittedAnswer,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final entry = MockDestinationCatalog.findByRiddleId(riddleId) ??
        MockDestinationCatalog.entries.first;
    final normalized = submittedAnswer
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
    final isCorrect = entry.acceptedAnswers.contains(normalized);
    return AnswerValidationResult(
      isCorrect: isCorrect,
      destination: isCorrect ? entry.destination : null,
    );
  }
}
