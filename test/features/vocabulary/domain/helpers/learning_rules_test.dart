import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word_progress/word_progress.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/learning_rules.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

void main() {
  group('LearningRules.nextProgress', () {
    test('a correct answer adds one', () {
      final WordProgress result = LearningRules.nextProgress(
        const WordProgress(wordId: 'a', correctCount: 1),
        isCorrect: true,
      );

      expect(result.correctCount, 2);
    });

    test('a wrong answer does not decrease progress', () {
      // The sequence correct, wrong, correct has to end at 2. This is the rule
      // most often implemented as "reset on mistake" by reflex.
      WordProgress progress = const WordProgress.initial('a');
      progress = LearningRules.nextProgress(progress, isCorrect: true);
      progress = LearningRules.nextProgress(progress, isCorrect: false);
      progress = LearningRules.nextProgress(progress, isCorrect: true);

      expect(progress.correctCount, 2);
    });

    test('the third correct answer learns the word in that same call', () {
      WordProgress progress = const WordProgress(wordId: 'a', correctCount: 2);
      final WordProgress before = progress;

      progress = LearningRules.nextProgress(progress, isCorrect: true);

      expect(progress.correctCount, LearningRules.threshold);
      expect(progress.isLearned, isTrue);
      expect(LearningRules.didJustLearn(before, progress), isTrue);
    });

    test('answers on a learned word change nothing', () {
      // Rule 8: they still move the streak, but neither progress nor pools.
      const WordProgress learned = WordProgress(
        wordId: 'a',
        correctCount: LearningRules.threshold,
      );

      expect(LearningRules.nextProgress(learned, isCorrect: true), learned);
      expect(LearningRules.nextProgress(learned, isCorrect: false), learned);
    });
  });

  group('LearningRules.didJustLearn', () {
    test('is false for a later answer on an already learned word', () {
      // Computing "learned" from the new value alone would fire here, and the
      // user would get a «Слово выучено» plate for a word learned two rounds ago.
      const WordProgress learned = WordProgress(
        wordId: 'a',
        correctCount: LearningRules.threshold,
      );

      expect(LearningRules.didJustLearn(learned, learned), isFalse);
    });

    test('is false while the word is still short of the threshold', () {
      expect(
        LearningRules.didJustLearn(
          const WordProgress(wordId: 'a', correctCount: 0),
          const WordProgress(wordId: 'a', correctCount: 1),
        ),
        isFalse,
      );
    });
  });

  group('LearningRules.poolForProgress', () {
    test('maps progress onto the three pools', () {
      expect(LearningRules.poolForProgress(0), WordPool.unseen);
      expect(LearningRules.poolForProgress(1), WordPool.learning);
      expect(LearningRules.poolForProgress(2), WordPool.learning);
      expect(
        LearningRules.poolForProgress(LearningRules.threshold),
        WordPool.learned,
      );
    });
  });

  group('LearningRules.countInProgress', () {
    test('counts only words between the first answer and the threshold', () {
      // This is the «Изучаю» number on home: not the size of the learning pool.
      final int count = LearningRules.countInProgress(<String, int>{
        'a': 0,
        'b': 1,
        'c': 2,
        'd': LearningRules.threshold,
      });

      expect(count, 2);
    });
  });
}
