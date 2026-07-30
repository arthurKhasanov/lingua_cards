import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/answer_tally/answer_tally.dart';

void main() {
  group('AnswerTally', () {
    test('counts each answer on its own side', () {
      AnswerTally tally = const AnswerTally.empty();
      for (final bool isCorrect in <bool>[true, false, true, true]) {
        tally = tally.withAnswer(isCorrect: isCorrect);
      }

      expect(tally.correct, 3);
      expect(tally.wrong, 1);
      expect(tally.total, 4);
    });

    test('accuracy is rounded, not truncated', () {
      // 2 of 3 is 66.67%, and 67 is the honest whole number. Truncation would
      // report 66 and quietly understate every session.
      const AnswerTally tally = AnswerTally(correct: 2, wrong: 1);
      expect(tally.accuracyPercent, 67);
    });

    test('accuracy before the first answer is zero, not a crash', () {
      const AnswerTally tally = AnswerTally.empty();
      expect(tally.accuracyPercent, 0);
      expect(tally.isEmpty, isTrue);
    });

    test('all right is a hundred, all wrong is nothing', () {
      expect(const AnswerTally(correct: 7, wrong: 0).accuracyPercent, 100);
      expect(const AnswerTally(correct: 0, wrong: 7).accuracyPercent, 0);
    });
  });
}
