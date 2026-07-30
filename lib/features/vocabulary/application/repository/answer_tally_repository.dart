import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/answer_tally/answer_tally.dart';

/// Right and wrong answers, counted for all time.
///
/// Its own repository rather than a pair of fields on `StreakRepository`: the two
/// answer different questions — «how long is the current run» against «how well
/// have I done overall» — and only one of them ever resets.
abstract interface class AnswerTallyRepository {
  Stream<AnswerTally> watch();

  Future<Result<AnswerTally>> read();

  /// Counts one answer and returns the tally after it.
  Future<Result<AnswerTally>> registerAnswer({required bool isCorrect});
}
