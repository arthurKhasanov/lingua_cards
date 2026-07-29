import 'package:equatable/equatable.dart';

/// The three numbers home shows.
///
/// [learning] is **not** the size of the learning pool: it counts words with
/// progress 1..2, the ones the user has actually started. The pool also holds
/// words a top-up moved in that nobody has answered yet, so the two numbers
/// legitimately differ — see `content.md`, key `homeStatsLearning`.
final class VocabularyStats extends Equatable {
  const VocabularyStats({
    required this.learned,
    required this.learning,
    required this.bestStreak,
  });

  const VocabularyStats.empty() : learned = 0, learning = 0, bestStreak = 0;

  /// Size of the learned pool.
  final int learned;

  /// Words with progress 1..2.
  final int learning;

  /// All-time record, never a per-session value.
  final int bestStreak;

  /// True on the very first launch: the home hint replaces the numbers.
  bool get isEmpty => learned == 0 && learning == 0 && bestStreak == 0;

  @override
  List<Object?> get props => [learned, learning, bestStreak];
}
