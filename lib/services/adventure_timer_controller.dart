import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/adventure_models.dart';

/// Visual urgency thresholds for the total adventure countdown.
enum TimerUrgency {
  /// > 40% remaining — Himalayan Green / Misty Sage
  normal,

  /// 15% – 40% remaining — Golden Sun
  warning,

  /// <= 15% remaining — Terracotta
  critical,
}

/// Manages the total adventure countdown independently from UI widgets.
///
/// Tracks an absolute [deadline] (`DateTime`) rather than relying solely on an
/// in-memory tick decrement, so remaining time always stays accurate across:
/// - hint requests
/// - incorrect answer submissions & retries
/// - app backgrounding / resuming
/// - external navigation apps (e.g., Google Maps in the future)
///
/// Future Supabase Integration:
/// Replace [startMockCountdown] with [restoreFromServerDeadline] using the
/// authoritative `deadline` timestamp returned by a Supabase Edge Function
/// (computed from Google Maps travel duration × pace multiplier + riddle allowance).
class AdventureTimerController extends ChangeNotifier {
  static const Duration _mockBaseTravelDuration = Duration(minutes: 15);
  static const Duration _mockRiddleAllowance = Duration(minutes: 5);

  DateTime? _deadline;
  Duration _totalDuration = Duration.zero;
  bool _isMockBaseline = true;
  Timer? _ticker;
  bool _disposed = false;

  DateTime? get deadline => _deadline;
  Duration get totalDuration => _totalDuration;
  bool get isMockBaseline => _isMockBaseline;
  bool get isRunning => _deadline != null && !isExpired;
  bool get isExpired => remaining == Duration.zero && _deadline != null;

  /// Elapsed duration since the timer started, clamped at `0`.
  Duration get elapsedDuration {
    if (_totalDuration <= Duration.zero) return Duration.zero;
    final elapsed = _totalDuration - remaining;
    return elapsed.isNegative ? Duration.zero : elapsed;
  }

  /// Dynamically computes remaining time from the absolute [deadline].
  Duration get remaining {
    final target = _deadline;
    if (target == null) return Duration.zero;
    final diff = target.difference(DateTime.now());
    if (diff.isNegative) return Duration.zero;
    if (_totalDuration > Duration.zero && diff > _totalDuration) {
      return _totalDuration;
    }
    return diff;
  }

  /// Normalized remaining progress in `[0.0, 1.0]` for the circular indicator.
  double get progress {
    if (_totalDuration.inMilliseconds <= 0) return 0.0;
    return (remaining.inMilliseconds / _totalDuration.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  /// Current color urgency level based on remaining percentage.
  TimerUrgency get urgency {
    final ratio = progress;
    if (ratio <= 0.15) return TimerUrgency.critical;
    if (ratio <= 0.40) return TimerUrgency.warning;
    return TimerUrgency.normal;
  }

  /// Formatted countdown string (`MM:SS`, or `HH:MM:SS` if 1 hour or longer).
  String get formattedRemaining {
    final rem = remaining;
    // Round up partial seconds while > 0 so display matches human expectation.
    final totalSeconds = rem.inMilliseconds > 0
        ? (rem.inMilliseconds / 1000).ceil()
        : 0;

    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    return '$mm:$ss';
  }

  /// Initializes a mock absolute deadline using the selected [pace] and [travelMode].
  ///
  /// Uses mock travel durations only; real travel duration will later be
  /// computed by the backend via Google Maps Routes/Directions API.
  void startMockCountdown({
    required AdventurePace pace,
    required TravelMode travelMode,
  }) {
    final modeFactor = switch (travelMode) {
      TravelMode.walk => 1.35,
      TravelMode.car => 1.0,
      TravelMode.motorbike => 0.9,
    };

    final mockTravelSeconds =
        (_mockBaseTravelDuration.inSeconds * modeFactor * pace.paceMultiplier)
            .round();
    final total = Duration(
      seconds: mockTravelSeconds + _mockRiddleAllowance.inSeconds,
    );

    restoreFromServerDeadline(
      deadline: DateTime.now().add(total),
      totalDuration: total,
      isMockBaseline: true,
    );
  }

  /// Restores or starts the countdown from an absolute server [deadline].
  void restoreFromServerDeadline({
    required DateTime deadline,
    required Duration totalDuration,
    bool isMockBaseline = false,
  }) {
    _deadline = deadline;
    _totalDuration = totalDuration;
    _isMockBaseline = isMockBaseline;
    _startTicker();
    notifyListeners();
  }

  /// Forces an immediate UI refresh from the absolute [deadline] (for example,
  /// when returning from background or an external maps app).
  void syncWithDeadline() {
    if (_disposed || _deadline == null) return;
    if (isExpired) {
      _ticker?.cancel();
      _ticker = null;
    }
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_disposed) return;
      if (isExpired) {
        _ticker?.cancel();
        _ticker = null;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _ticker = null;
    super.dispose();
  }
}
