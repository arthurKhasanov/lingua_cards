import 'dart:math';

import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';

/// Picks the translation shown under a word: either the true one, or one
/// borrowed from a different word.
///
/// Runs on **every showing**, not once per word — the same word gives a true
/// translation in one round and a false one in the next. That is the whole game.
final class TranslationPicker {
  const TranslationPicker._();

  /// Probability that the proposed translation is the true one.
  static const double trueTranslationChance = 0.5;

  /// Builds one card for [target].
  ///
  /// [others] is where a false translation comes from. The dataset guarantees no
  /// two words share a translation (`content.md`), so a translation taken from
  /// another word is *always* wrong for this one — the correctness of this
  /// function rests on that guarantee, not on a comparison here. The comparison
  /// is still made, because the guarantee lives in a data file that a future
  /// edit could break.
  ///
  /// [random] is a parameter, not a field or a global: otherwise "half the cards
  /// are false" is untestable.
  static StudyCard pick({
    required Word target,
    required List<Word> others,
    required Random random,
  }) {
    final bool wantsTrue = random.nextDouble() < trueTranslationChance;

    if (wantsTrue) {
      return StudyCard(
        word: target,
        proposedTranslation: target.translation,
        isTranslationCorrect: true,
      );
    }

    final String? falseTranslation = _pickFalseTranslation(
      target: target,
      others: others,
      random: random,
    );

    if (falseTranslation == null) {
      // Nothing to borrow: a one-word dictionary, or every other word happens to
      // share this translation. Showing the true one is the only honest fallback —
      // inventing a false translation would let the user argue with the app.
      return StudyCard(
        word: target,
        proposedTranslation: target.translation,
        isTranslationCorrect: true,
      );
    }

    return StudyCard(
      word: target,
      proposedTranslation: falseTranslation,
      isTranslationCorrect: false,
    );
  }

  static String? _pickFalseTranslation({
    required Word target,
    required List<Word> others,
    required Random random,
  }) {
    final List<String> candidates = others
        .where((Word word) => word.id != target.id)
        .map((Word word) => word.translation)
        .where((String translation) => translation != target.translation)
        .toList(growable: false);

    if (candidates.isEmpty) {
      return null;
    }

    return candidates[random.nextInt(candidates.length)];
  }
}
