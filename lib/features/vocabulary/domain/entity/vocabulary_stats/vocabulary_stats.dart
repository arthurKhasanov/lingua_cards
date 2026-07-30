import 'package:equatable/equatable.dart';

/// Everything home shows.
///
/// [learning] is **not** the size of the learning pool: it counts words with
/// progress 1..2, the ones the user has actually started. It is no longer drawn
/// («Изучаю» removed 2026-07-30) but still decides [isEmpty] — a user who has only
/// answered wrongly has learned nothing and holds no record, and the first-run
/// hint would be a lie to them.
///
/// [accuracyPercent] is derived from [correct] and [wrong] rather than stored: a
/// third number can disagree with the two it comes from.
final class VocabularyStats extends Equatable {
  const VocabularyStats({
    required this.learned,
    required this.learning,
    required this.currentStreak,
    required this.bestStreak,
    required this.correct,
    required this.wrong,
    required this.total,
  });

  const VocabularyStats.empty()
    : learned = 0,
      learning = 0,
      currentStreak = 0,
      bestStreak = 0,
      correct = 0,
      wrong = 0,
      total = 0;

  /// Size of the learned pool.
  final int learned;

  /// Words with progress 1..2.
  final int learning;

  /// Consecutive correct answers right now.
  final int currentStreak;

  /// All-time record, never a per-session value.
  final int bestStreak;

  /// Answers given, split by outcome. All-time, like the record.
  final int correct;
  final int wrong;

  /// Answers given at all.
  int get answered => correct + wrong;

  /// Whole percent of correct answers, 0 before the first answer.
  int get accuracyPercent {
    if (answered == 0) {
      return 0;
    }
    return (correct * 100 / answered).round();
  }

  /// Share of answers that were correct, 0..1. Home's bar draws this.
  ///
  /// **Not `learned / total`**, which is what the bar used to draw: a word takes
  /// three correct answers, so that version stayed flat at zero through two full
  /// rounds of correct answering and read as broken. This one moves on the first
  /// answer, and it is the same ratio as [accuracyPercent] — the bar and the
  /// percent beside it cannot disagree.
  double get accuracyFraction => answered == 0 ? 0 : correct / answered;

  /// Size of the dictionary.
  ///
  /// Carried here so that "everything is learned" is a question the domain
  /// answers. A screen comparing [learned] with a literal 50 would break the day
  /// a 51st word is added, and it would break silently.
  final int total;

  /// True on the very first launch: the home hint replaces the numbers.
  bool get isEmpty =>
      learned == 0 && learning == 0 && bestStreak == 0 && answered == 0;

  /// Nothing left to learn. False while the dictionary is unknown ([total] zero),
  /// so a failed read never congratulates the user by accident.
  bool get isEverythingLearned => total > 0 && learned >= total;

  @override
  List<Object?> get props => [
    learned,
    learning,
    currentStreak,
    bestStreak,
    correct,
    wrong,
    total,
  ];
}
