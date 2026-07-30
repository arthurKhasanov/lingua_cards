import 'package:equatable/equatable.dart';

/// How many answers were right and how many were wrong, for all time.
///
/// Separate from [Streak] on purpose: a streak is about *consecutive* answers and
/// resets, a tally only ever grows. Putting both in one type would make «reset the
/// streak» ambiguous.
///
/// Accuracy is derived, never stored — a stored percentage is a third number that
/// can disagree with the two it comes from.
final class AnswerTally extends Equatable {
  const AnswerTally({required this.correct, required this.wrong});

  const AnswerTally.empty() : correct = 0, wrong = 0;

  final int correct;
  final int wrong;

  int get total => correct + wrong;

  /// Whole percent, 0 before the first answer.
  ///
  /// Zero rather than «—» because the screen shows a number: the honest reading of
  /// "no answers yet" is 0%, and the counts beside it say why.
  int get accuracyPercent {
    if (total == 0) {
      return 0;
    }
    return (correct * 100 / total).round();
  }

  bool get isEmpty => total == 0;

  AnswerTally withAnswer({required bool isCorrect}) {
    return AnswerTally(
      correct: isCorrect ? correct + 1 : correct,
      wrong: isCorrect ? wrong : wrong + 1,
    );
  }

  @override
  List<Object?> get props => [correct, wrong];
}
