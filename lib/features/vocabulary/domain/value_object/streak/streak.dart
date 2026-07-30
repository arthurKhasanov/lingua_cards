import 'package:equatable/equatable.dart';

/// Consecutive correct answers, and the all-time best.
///
/// Transitions are pure and total: every answer produces a new [Streak], and the
/// record can only be raised. Keeping the arithmetic here — instead of in the
/// repository or the bloc — is what makes "the record never goes down" a property
/// of the type rather than a habit of three call sites.
///
/// A snap back is not an answer and never reaches this class.
final class Streak extends Equatable {
  const Streak({required this.current, required this.best});

  const Streak.initial() : current = 0, best = 0;

  /// Consecutive correct answers right now. Persisted since 2026-07-30: a cold
  /// start used to drop a run of correct answers with nothing to tell the user
  /// why (`HiveStreakRepository`).
  final int current;

  /// All-time maximum. Persisted, monotonic.
  final int best;

  /// Correct answer: one step up, and the record follows if it was passed.
  Streak onCorrect() {
    final int next = current + 1;
    return Streak(current: next, best: next > best ? next : best);
  }

  /// Any wrong answer: back to zero. The record is untouched — that is the whole
  /// point of having two numbers.
  Streak onWrong() => Streak(current: 0, best: best);

  @override
  List<Object?> get props => [current, best];
}
