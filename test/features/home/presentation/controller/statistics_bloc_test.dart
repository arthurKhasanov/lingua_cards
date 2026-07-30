import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/watch_stats.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/vocabulary_stats/vocabulary_stats.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

import '../../../vocabulary/fake/fake_repositories.dart';

List<Word> _dictionary(int count) {
  return List<Word>.generate(
    count,
    (int i) => Word(id: 'w-$i', word: 'word-$i', translation: 'перевод-$i'),
  );
}

void main() {
  late FakeWordPoolRepository pools;
  late FakeStreakRepository streaks;

  StatisticsBloc build({int dictionarySize = 50}) {
    return StatisticsBloc(
      watchStats: WatchStats(
        pools: pools,
        streaks: streaks,
        tally: FakeAnswerTallyRepository(),
        wordSource: FakeWordSourceRepository(_dictionary(dictionarySize)),
      ),
    );
  }

  setUp(() {
    pools = FakeWordPoolRepository();
    streaks = FakeStreakRepository();
  });

  tearDown(() {
    pools.dispose();
    streaks.dispose();
  });

  group('StatisticsBloc', () {
    blocTest<StatisticsBloc, StatisticsState>(
      'emits the current numbers on start',
      setUp: () {
        pools = FakeWordPoolRepository(
          pools: <WordPool, List<String>>{
            WordPool.learned: <String>['a', 'b', 'c'],
            WordPool.learning: <String>['d', 'e'],
          },
          progress: <String, int>{'a': 3, 'b': 3, 'c': 3, 'd': 1, 'e': 0},
        );
        streaks = FakeStreakRepository(const Streak(current: 0, best: 4));
      },
      build: build,
      act: (StatisticsBloc bloc) => bloc.add(const StatisticsStarted()),
      expect: () => <Matcher>[
        isA<StatisticsLoaded>()
            .having((StatisticsLoaded s) => s.stats.learned, 'learned', 3)
            // Two words in the learning pool, one of them ever answered
            // correctly: «Изучаю» is 1, not 2.
            .having((StatisticsLoaded s) => s.stats.learning, 'learning', 1)
            .having((StatisticsLoaded s) => s.stats.bestStreak, 'best', 4),
      ],
    );

    blocTest<StatisticsBloc, StatisticsState>(
      'a write to the pools produces a second state',
      build: build,
      act: (StatisticsBloc bloc) async {
        bloc.add(const StatisticsStarted());
        await Future<void>.delayed(Duration.zero);
        await pools.save(
          const PoolsSnapshot(
            wordIdsByPool: <WordPool, List<String>>{
              WordPool.learned: <String>['a'],
            },
            progressByWordId: <String, int>{'a': 3, 'b': 2},
          ),
        );
      },
      // This is rule 1: returning from a round needs no navigation parameter and
      // no manual refresh.
      expect: () => <Matcher>[
        isA<StatisticsLoaded>().having(
          (StatisticsLoaded s) => s.stats.learned,
          'learned',
          0,
        ),
        isA<StatisticsLoaded>()
            .having((StatisticsLoaded s) => s.stats.learned, 'learned', 1)
            .having((StatisticsLoaded s) => s.stats.learning, 'learning', 1),
      ],
    );

    blocTest<StatisticsBloc, StatisticsState>(
      'a second Started does not open a second subscription',
      build: build,
      act: (StatisticsBloc bloc) async {
        bloc.add(const StatisticsStarted());
        bloc.add(const StatisticsStarted());
        await Future<void>.delayed(Duration.zero);
        await pools.save(
          const PoolsSnapshot(
            wordIdsByPool: <WordPool, List<String>>{
              WordPool.learned: <String>['a'],
            },
            progressByWordId: <String, int>{'a': 3},
          ),
        );
      },
      // droppable(): without it every update would arrive twice after a return
      // from the study screen.
      expect: () => <Matcher>[
        isA<StatisticsLoaded>().having(
          (StatisticsLoaded s) => s.stats.learned,
          'learned',
          0,
        ),
        isA<StatisticsLoaded>().having(
          (StatisticsLoaded s) => s.stats.learned,
          'learned',
          1,
        ),
      ],
    );

    blocTest<StatisticsBloc, StatisticsState>(
      'every word learned gives the all-learned state',
      setUp: () {
        pools = FakeWordPoolRepository(
          pools: <WordPool, List<String>>{
            WordPool.learned: List<String>.generate(50, (int i) => 'w-$i'),
          },
          progress: <String, int>{for (int i = 0; i < 50; i++) 'w-$i': 3},
        );
      },
      build: build,
      act: (StatisticsBloc bloc) => bloc.add(const StatisticsStarted()),
      expect: () => <Matcher>[isA<StatisticsAllLearned>()],
    );

    blocTest<StatisticsBloc, StatisticsState>(
      'a bigger dictionary is not "all learned" at fifty',
      setUp: () {
        pools = FakeWordPoolRepository(
          pools: <WordPool, List<String>>{
            WordPool.learned: List<String>.generate(50, (int i) => 'w-$i'),
          },
        );
      },
      // The reason the count comes from the dataset instead of a literal in the
      // bloc: a 51st word would otherwise congratulate the user too early.
      build: () => build(dictionarySize: 51),
      act: (StatisticsBloc bloc) => bloc.add(const StatisticsStarted()),
      expect: () => <Matcher>[isA<StatisticsLoaded>()],
    );

    test('starts from the initial state with three zeros', () {
      final StatisticsBloc bloc = build();

      expect(bloc.state, isA<StatisticsInitial>());
      expect(bloc.state.stats, const VocabularyStats.empty());

      bloc.close();
    });
  });
}
