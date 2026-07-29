import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

void main() {
  group('Streak', () {
    test('correct answer raises the current value', () {
      expect(
        const Streak(current: 2, best: 5).onCorrect(),
        const Streak(current: 3, best: 5),
      );
    });

    test('wrong answer resets the current value and keeps the record', () {
      expect(
        const Streak(current: 4, best: 5).onWrong(),
        const Streak(current: 0, best: 5),
      );
    });

    test('the record follows the current value past the old maximum', () {
      expect(
        const Streak(current: 5, best: 5).onCorrect(),
        const Streak(current: 6, best: 6),
      );
    });

    test('sequence correct, correct, wrong, correct', () {
      // The record has to survive the reset in the middle: this is exactly the
      // case where holding one number instead of two would lose it.
      final Streak result = const Streak.initial()
          .onCorrect()
          .onCorrect()
          .onWrong()
          .onCorrect();

      expect(result, const Streak(current: 1, best: 2));
    });

    test('the record never goes down over a long mixed sequence', () {
      Streak streak = const Streak.initial();
      int best = 0;

      for (final bool isCorrect in <bool>[
        true,
        true,
        true,
        false,
        true,
        false,
        false,
        true,
        true,
      ]) {
        streak = isCorrect ? streak.onCorrect() : streak.onWrong();
        expect(streak.best, greaterThanOrEqualTo(best));
        best = streak.best;
      }

      expect(streak.best, 3);
      expect(streak.current, 2);
    });
  });
}
