import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/watch_stats.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/vocabulary_stats/vocabulary_stats.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

import '../../fake/fake_repositories.dart';

List<Word> _dictionary(int count) {
  return List<Word>.generate(
    count,
    (int i) => Word(id: 'w-$i', word: 'word-$i', translation: 'перевод-$i'),
  );
}

void main() {
  group('WatchStats', () {
    test('emits the current values without waiting for a write', () async {
      // Home subscribes on open and has to show numbers immediately; both
      // repositories only emit on write.
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learned: <String>['a', 'b'],
          WordPool.learning: <String>['c', 'd', 'e'],
        },
        progress: <String, int>{'a': 3, 'b': 3, 'c': 1, 'd': 2, 'e': 0},
      );
      final FakeStreakRepository streaks = FakeStreakRepository(
        const Streak(current: 2, best: 7),
      );

      final VocabularyStats stats = await WatchStats(
        pools: pools,
        streaks: streaks,
        tally: FakeAnswerTallyRepository(),
        wordSource: FakeWordSourceRepository(_dictionary(50)),
      )().first;

      expect(stats.learned, 2);
      // Three words sit in the learning pool, but only two have been answered
      // correctly at least once. «Изучаю» counts the latter — the whole reason
      // this lives in the domain and not in the widget.
      expect(stats.learning, 2);
      expect(stats.bestStreak, 7);

      pools.dispose();
      streaks.dispose();
    });

    test('a pool write pushes new numbers', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository();
      final FakeStreakRepository streaks = FakeStreakRepository();

      final Future<List<VocabularyStats>> collected = WatchStats(
        pools: pools,
        streaks: streaks,
        tally: FakeAnswerTallyRepository(),
        wordSource: FakeWordSourceRepository(_dictionary(50)),
      )().take(2).toList();

      // Gives the subscription a turn of the event loop before writing.
      await Future<void>.delayed(Duration.zero);
      await pools.save(
        const PoolsSnapshot(
          wordIdsByPool: <WordPool, List<String>>{
            WordPool.learned: <String>['a'],
          },
          progressByWordId: <String, int>{'a': 3, 'b': 1},
        ),
      );

      final List<VocabularyStats> stats = await collected;

      expect(stats.first.isEmpty, isTrue);
      expect(stats.last.learned, 1);
      expect(stats.last.learning, 1);

      pools.dispose();
      streaks.dispose();
    });

    test('a streak write pushes new numbers', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository();
      final FakeStreakRepository streaks = FakeStreakRepository();

      final Future<List<VocabularyStats>> collected = WatchStats(
        pools: pools,
        streaks: streaks,
        tally: FakeAnswerTallyRepository(),
        wordSource: FakeWordSourceRepository(_dictionary(50)),
      )().take(2).toList();

      await Future<void>.delayed(Duration.zero);
      await streaks.registerAnswer(isCorrect: true);

      final List<VocabularyStats> stats = await collected;

      expect(stats.last.bestStreak, 1);

      pools.dispose();
      streaks.dispose();
    });

    test('storage failures degrade to three zeros', () async {
      // Nothing is shown to the user about storage: zeros are the honest answer.
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        readFailure: const VocabularyStorageFailure(),
      );
      final FakeStreakRepository streaks = FakeStreakRepository();

      final VocabularyStats stats = await WatchStats(
        pools: pools,
        streaks: streaks,
        tally: FakeAnswerTallyRepository(),
        wordSource: FakeWordSourceRepository(_dictionary(50)),
      )().first;

      expect(stats.isEmpty, isTrue);
      expect(stats.learned, 0);
      // The dictionary is still readable, so "everything learned" stays false.
      expect(stats.isEverythingLearned, isFalse);

      pools.dispose();
      streaks.dispose();
    });

    test('a fresh install reads as the first-run state', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.unseen: List<String>.generate(50, (int i) => 'w-$i'),
        },
      );
      final FakeStreakRepository streaks = FakeStreakRepository();

      final VocabularyStats stats = await WatchStats(
        pools: pools,
        streaks: streaks,
        tally: FakeAnswerTallyRepository(),
        wordSource: FakeWordSourceRepository(_dictionary(50)),
      )().first;

      // Fifty words waiting, nothing started: home shows the hint, not an
      // empty screen.
      expect(stats.isEmpty, isTrue);

      pools.dispose();
      streaks.dispose();
    });
  });
}
