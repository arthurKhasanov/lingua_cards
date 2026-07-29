import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word_progress/word_progress.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// The rules of learning, as pure functions.
///
/// Nothing here touches storage, Flutter or time, so the tests need no fakes and
/// no `await`. This is the reason `vocabulary` is a module of its own: if any of
/// these rules is found in `home`, `study` or `core`, it is a defect to be moved
/// back here.
///
/// The threshold itself lives on [WordProgress] — see the note there.
final class LearningRules {
  const LearningRules._();

  /// Correct answers needed to learn a word: cumulative, not in a row.
  static const int threshold = WordProgress.threshold;

  /// Whether the user's judgement matched the truth of the card.
  static bool isAnswerCorrect(StudyCard card, Verdict verdict) {
    return card.isAnsweredCorrectlyBy(verdict);
  }

  /// Progress after one answer.
  ///
  /// A wrong answer returns the input unchanged: progress never decreases, and a
  /// word already learned stays put — answers on it only move the streak.
  static WordProgress nextProgress(
    WordProgress progress, {
    required bool isCorrect,
  }) {
    return progress.next(isCorrect: isCorrect);
  }

  /// Whether this progress means the word is learned.
  static bool isLearned(int correctCount) => correctCount >= threshold;

  /// The pool a word with this progress belongs to.
  ///
  /// Progress 0 reads as [WordPool.unseen] here, but a word can sit in
  /// `learning` with progress 0: a top-up moves words in before they are ever
  /// answered. Pool membership is stored, this function only says where progress
  /// alone would put it — which is what the transition after an answer needs.
  static WordPool poolForProgress(int correctCount) {
    if (isLearned(correctCount)) {
      return WordPool.learned;
    }
    return correctCount > 0 ? WordPool.learning : WordPool.unseen;
  }

  /// Whether this answer is the one that finished the word.
  ///
  /// Deliberately takes both sides: "was not learned, is learned now". Computing
  /// it from the new value alone would fire again on every later answer to the
  /// same word.
  static bool didJustLearn(WordProgress before, WordProgress after) {
    return !isLearned(before.correctCount) && isLearned(after.correctCount);
  }

  /// Words counted as «Изучаю» on home: progress started, not finished.
  static int countInProgress(Map<String, int> progressByWordId) {
    return progressByWordId.values
        .where((int count) => count > 0 && count < threshold)
        .length;
  }
}
