import 'dart:math';

import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/translation_picker.dart';

/// Result of a top-up: the two pools as they should be stored afterwards.
final class TopUpResult {
  const TopUpResult({required this.learning, required this.unseen});

  final List<String> learning;
  final List<String> unseen;
}

/// Assembling a round: topping up the learning pool and building its cards.
///
/// Pure functions. The top-up lives here rather than in the bloc, so that "bring
/// the learning pool up to ten" is a rule of the domain that a screen cannot
/// paraphrase.
final class RoundBuilder {
  const RoundBuilder._();

  /// Brings [learning] **up to** [Round.size] using words from [unseen].
  ///
  /// Phrased as a target, not as an amount: calling it twice is harmless, which
  /// matters because `StartRound` is allowed to run again at any moment. "Add ten"
  /// would burn ten fresh words on the second call.
  ///
  /// Takes fewer than needed when [unseen] runs out — the round is then shorter
  /// than ten cards, which is the documented edge case, not a failure.
  static TopUpResult topUpLearning({
    required List<String> learning,
    required List<String> unseen,
    required Random random,
  }) {
    final int missing = Round.size - learning.length;
    if (missing <= 0 || unseen.isEmpty) {
      return TopUpResult(
        learning: List<String>.unmodifiable(learning),
        unseen: List<String>.unmodifiable(unseen),
      );
    }

    final List<String> pool = List<String>.of(unseen)..shuffle(random);
    final int take = missing < pool.length ? missing : pool.length;

    return TopUpResult(
      learning: List<String>.unmodifiable(<String>[
        ...learning,
        ...pool.take(take),
      ]),
      unseen: List<String>.unmodifiable(pool.skip(take)),
    );
  }

  /// Builds a round out of [roundWords]: one card per word, order shuffled.
  ///
  /// A word never repeats inside a round — which is why no word can be learned in
  /// fewer than three rounds. [dictionary] is the pool false translations are
  /// borrowed from, and it is the whole dictionary rather than the round: with only
  /// ten words to choose from, a false translation would start looking familiar.
  static Round build({
    required List<Word> roundWords,
    required List<Word> dictionary,
    required Random random,
  }) {
    final List<Word> ordered = List<Word>.of(roundWords)..shuffle(random);

    final List<StudyCard> cards = ordered
        .map(
          (Word word) => TranslationPicker.pick(
            target: word,
            others: dictionary,
            random: random,
          ),
        )
        .toList(growable: false);

    return Round(cards: cards);
  }
}
