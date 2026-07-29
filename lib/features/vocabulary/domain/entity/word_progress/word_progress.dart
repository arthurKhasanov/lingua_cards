import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// How far one word has travelled towards being learned.
///
/// Counts **correct answers only**, cumulatively — not in a row. A wrong answer
/// does not decrease it, which is why this is a counter and not a score.
final class WordProgress extends Equatable {
  const WordProgress({required this.wordId, required this.correctCount})
    : assert(
        correctCount >= 0 && correctCount <= threshold,
        'progress is 0..$threshold, got $correctCount',
      );

  const WordProgress.initial(this.wordId) : correctCount = 0;

  /// Correct answers that move a word into [WordPool.learned].
  ///
  /// The threshold lives on the entity, not in `learning_rules`, so that the
  /// invariant above can be asserted without `helpers` and `entity` importing
  /// each other. `learning_rules` reads it from here.
  static const int threshold = 3;

  final String wordId;

  /// 0..[threshold]. Only ever grows.
  final int correctCount;

  bool get isLearned => correctCount >= threshold;

  /// Words counted as «Изучаю» on home: started, not finished.
  ///
  /// This is the number the label refers to — not the size of the `learning`
  /// pool, which also holds words a top-up picked up but nobody has answered yet
  /// (`content.md`, key `homeStatsLearning`).
  bool get isInProgress => correctCount > 0 && correctCount < threshold;

  /// The pool this progress puts the word in.
  WordPool get pool {
    if (isLearned) {
      return WordPool.learned;
    }
    return correctCount > 0 ? WordPool.learning : WordPool.unseen;
  }

  /// One correct answer later. A wrong answer returns the same progress —
  /// the caller does not need a branch, and the rule cannot be forgotten.
  WordProgress next({required bool isCorrect}) {
    if (!isCorrect || isLearned) {
      return this;
    }
    return WordProgress(wordId: wordId, correctCount: correctCount + 1);
  }

  @override
  List<Object?> get props => [wordId, correctCount];
}
