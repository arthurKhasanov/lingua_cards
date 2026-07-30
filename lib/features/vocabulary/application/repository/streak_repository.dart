import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

/// The streak: current and record.
///
/// **The current value lives here, not in the bloc.** A bloc is recreated with its
/// screen, so a streak kept there would reset every time the user stepped out to
/// home and came back — while the spec counts it across all answers.
///
/// **Both numbers are persisted** (revision 2026-07-30, founder's call). The
/// current value used to be memory only, so killing the app dropped a run of
/// correct answers on the floor — and from the user's side nothing distinguishes
/// that from a wrong answer they never gave. A streak is a fact about their
/// answers, and facts about answers are written down.
abstract interface class StreakRepository {
  Stream<Streak> watch();

  Future<Result<Streak>> read();

  /// Records one answer and returns the streak after it.
  ///
  /// The arithmetic itself belongs to `Streak`; this only decides when to persist
  /// the record — which is only when it actually grew.
  Future<Result<Streak>> registerAnswer({required bool isCorrect});
}
