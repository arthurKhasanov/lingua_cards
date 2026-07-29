import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

/// The streak: current and record.
///
/// **The current value lives here, not in the bloc.** A bloc is recreated with its
/// screen, so a streak kept there would reset every time the user stepped out to
/// home and came back — while the spec counts it across all answers. The record is
/// persisted; the current value is memory only and starts at zero on a cold launch.
abstract interface class StreakRepository {
  Stream<Streak> watch();

  Future<Result<Streak>> read();

  /// Records one answer and returns the streak after it.
  ///
  /// The arithmetic itself belongs to `Streak`; this only decides when to persist
  /// the record — which is only when it actually grew.
  Future<Result<Streak>> registerAnswer({required bool isCorrect});
}
