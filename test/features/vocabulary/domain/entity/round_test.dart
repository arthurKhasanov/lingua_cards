import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/answer/answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

StudyCard _card(int index, {bool isTranslationCorrect = true}) {
  return StudyCard(
    word: Word(
      id: 'id-$index',
      word: 'word-$index',
      translation: 'translation-$index',
    ),
    proposedTranslation: 'translation-$index',
    isTranslationCorrect: isTranslationCorrect,
  );
}

Answer _answer(StudyCard card, {required bool isCorrect}) {
  return Answer(
    card: card,
    verdict: Verdict.translationCorrect,
    isCorrect: isCorrect,
  );
}

void main() {
  group('Round', () {
    test('an empty round starts at position zero and is not finished', () {
      final Round round = Round(
        cards: List<StudyCard>.generate(Round.size, _card),
      );

      expect(round.position, 0);
      expect(round.isFinished, isFalse);
      expect(round.currentCard, round.cards.first);
      expect(round.correctCount, 0);
      expect(round.accuracyPercent, 0);
    });

    test('position follows the answers, so the two cannot drift apart', () {
      Round round = Round(cards: List<StudyCard>.generate(Round.size, _card));

      round = round.withAnswer(_answer(round.cards[0], isCorrect: true));
      round = round.withAnswer(_answer(round.cards[1], isCorrect: false));
      round = round.withAnswer(_answer(round.cards[2], isCorrect: true));

      expect(round.position, 3);
      expect(round.currentCard, round.cards[3]);
      expect(round.correctCount, 2);
      expect(round.accuracyPercent, 67);
    });

    test('a fully answered round is finished and has no current card', () {
      Round round = Round(cards: List<StudyCard>.generate(Round.size, _card));

      for (int i = 0; i < Round.size; i++) {
        round = round.withAnswer(_answer(round.cards[i], isCorrect: i.isEven));
      }

      expect(round.isFinished, isTrue);
      expect(round.currentCard, isNull);
      expect(round.correctCount, 5);
      expect(round.accuracyPercent, 50);
    });

    test('a short round finishes on its own length, not on Round.size', () {
      // The unseen pool ran out: seven cards is a legitimate round, and the
      // result screen shows «N из 7».
      Round round = Round(cards: List<StudyCard>.generate(7, _card));

      for (int i = 0; i < 7; i++) {
        round = round.withAnswer(_answer(round.cards[i], isCorrect: true));
      }

      expect(round.isFinished, isTrue);
      expect(round.correctCount, 7);
      expect(round.accuracyPercent, 100);
    });
  });

  group('StudyCard', () {
    test('correctness is the verdict matching the truth of the card', () {
      final StudyCard trueCard = _card(1);
      final StudyCard falseCard = _card(2, isTranslationCorrect: false);

      // All four combinations, because this is the rule the whole product rests
      // on and it is the easiest one to invert by accident.
      expect(
        trueCard.isAnsweredCorrectlyBy(Verdict.translationCorrect),
        isTrue,
      );
      expect(trueCard.isAnsweredCorrectlyBy(Verdict.translationFalse), isFalse);
      expect(
        falseCard.isAnsweredCorrectlyBy(Verdict.translationCorrect),
        isFalse,
      );
      expect(falseCard.isAnsweredCorrectlyBy(Verdict.translationFalse), isTrue);
    });
  });

  group('WordPool', () {
    test('has no way back', () {
      // Not a behavioural test but a structural one: unlearning must be
      // unexpressible, not merely unimplemented.
      expect(WordPool.unseen.next, WordPool.learning);
      expect(WordPool.learning.next, WordPool.learned);
      expect(WordPool.learned.next, isNull);
    });
  });
}
