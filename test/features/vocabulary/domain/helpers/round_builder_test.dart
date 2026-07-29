import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/round_builder.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/translation_picker.dart';

List<String> _ids(int count, {String prefix = 'w'}) {
  return List<String>.generate(count, (int i) => '$prefix-$i');
}

List<Word> _words(int count) {
  return List<Word>.generate(
    count,
    (int i) => Word(id: 'w-$i', word: 'word-$i', translation: 'перевод-$i'),
  );
}

void main() {
  group('RoundBuilder.topUpLearning', () {
    test('fills an empty learning pool up to the round size', () {
      final TopUpResult result = RoundBuilder.topUpLearning(
        learning: <String>[],
        unseen: _ids(50),
        random: Random(42),
      );

      expect(result.learning, hasLength(Round.size));
      expect(result.unseen, hasLength(50 - Round.size));
    });

    test('tops up a partially filled pool by exactly what is missing', () {
      final TopUpResult result = RoundBuilder.topUpLearning(
        learning: _ids(7, prefix: 'l'),
        unseen: _ids(20),
        random: Random(42),
      );

      expect(result.learning, hasLength(Round.size));
      expect(result.unseen, hasLength(17));
      // The words already in the pool stay in it.
      expect(result.learning.take(7), _ids(7, prefix: 'l'));
    });

    test('is idempotent: a full pool takes nothing', () {
      final List<String> unseen = _ids(20);

      final TopUpResult result = RoundBuilder.topUpLearning(
        learning: _ids(Round.size, prefix: 'l'),
        unseen: unseen,
        random: Random(42),
      );

      // This is why the rule is phrased as "bring up to ten" and not "add ten":
      // StartRound may run twice, and the second call must not burn fresh words.
      expect(result.learning, hasLength(Round.size));
      expect(result.unseen, unseen);
    });

    test('a second call in a row changes nothing', () {
      final TopUpResult first = RoundBuilder.topUpLearning(
        learning: <String>[],
        unseen: _ids(50),
        random: Random(1),
      );
      final TopUpResult second = RoundBuilder.topUpLearning(
        learning: first.learning,
        unseen: first.unseen,
        random: Random(2),
      );

      expect(second.learning, first.learning);
      expect(second.unseen, first.unseen);
    });

    test('takes what is left when unseen runs out', () {
      final TopUpResult result = RoundBuilder.topUpLearning(
        learning: _ids(4, prefix: 'l'),
        unseen: _ids(3),
        random: Random(42),
      );

      // Seven words means a seven-card round: the documented edge case, not an
      // error.
      expect(result.learning, hasLength(7));
      expect(result.unseen, isEmpty);
    });

    test('an exhausted unseen pool leaves learning as it was', () {
      final TopUpResult result = RoundBuilder.topUpLearning(
        learning: _ids(2, prefix: 'l'),
        unseen: <String>[],
        random: Random(42),
      );

      expect(result.learning, _ids(2, prefix: 'l'));
      expect(result.unseen, isEmpty);
    });
  });

  group('RoundBuilder.build', () {
    test('builds one card per word and never repeats a word', () {
      final List<Word> dictionary = _words(50);
      final List<Word> roundWords = dictionary.take(Round.size).toList();

      final Round round = RoundBuilder.build(
        roundWords: roundWords,
        dictionary: dictionary,
        random: Random(42),
      );

      expect(round.cards, hasLength(Round.size));
      expect(
        round.cards.map((StudyCard c) => c.word.id).toSet(),
        hasLength(Round.size),
      );
      expect(
        round.cards.map((StudyCard c) => c.word.id).toSet(),
        roundWords.map((Word w) => w.id).toSet(),
      );
    });

    test('a shorter word list gives a shorter round', () {
      final List<Word> dictionary = _words(50);

      final Round round = RoundBuilder.build(
        roundWords: dictionary.take(4).toList(),
        dictionary: dictionary,
        random: Random(42),
      );

      expect(round.cards, hasLength(4));
      expect(round.isFinished, isFalse);
    });

    test('order is shuffled, not the order it was given in', () {
      final List<Word> dictionary = _words(50);
      final List<Word> roundWords = dictionary.take(Round.size).toList();

      final Round round = RoundBuilder.build(
        roundWords: roundWords,
        dictionary: dictionary,
        random: Random(7),
      );

      expect(
        round.cards.map((StudyCard c) => c.word.id).toList(),
        isNot(roundWords.map((Word w) => w.id).toList()),
      );
    });
  });

  group('TranslationPicker', () {
    test('proposes a false translation about half the time', () {
      final List<Word> dictionary = _words(50);
      final Random random = Random(42);
      int falseCount = 0;

      for (int i = 0; i < 1000; i++) {
        final StudyCard card = TranslationPicker.pick(
          target: dictionary.first,
          others: dictionary,
          random: random,
        );
        if (!card.isTranslationCorrect) {
          falseCount++;
        }
      }

      // Fixed seed, so this is deterministic — without an injected Random the
      // rule "50% false" could not be asserted at all.
      expect(falseCount, inInclusiveRange(450, 550));
    });

    test('a false translation always differs from the true one', () {
      final List<Word> dictionary = _words(50);
      final Random random = Random(11);

      for (final Word target in dictionary) {
        for (int i = 0; i < 20; i++) {
          final StudyCard card = TranslationPicker.pick(
            target: target,
            others: dictionary,
            random: random,
          );

          if (card.isTranslationCorrect) {
            expect(card.proposedTranslation, target.translation);
          } else {
            expect(card.proposedTranslation, isNot(target.translation));
          }
        }
      }
    });

    test('falls back to the true translation with nothing to borrow', () {
      // A one-word dictionary: proposing an invented translation would let the
      // user argue with the app, so the honest fallback is the true one.
      final List<Word> single = _words(1);
      final Random random = Random(3);

      for (int i = 0; i < 20; i++) {
        final StudyCard card = TranslationPicker.pick(
          target: single.first,
          others: single,
          random: random,
        );

        expect(card.isTranslationCorrect, isTrue);
        expect(card.proposedTranslation, single.first.translation);
      }
    });
  });
}
