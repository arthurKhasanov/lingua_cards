import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/answer_tally_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/streak_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_source_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/vocabulary_stats/vocabulary_stats.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/learning_rules.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/answer_tally/answer_tally.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// The three numbers home shows, as a stream.
///
/// Lives here and not in the home bloc on purpose. `learned.length`,
/// `countInProgress(progress)` and `best` are small sums, but they are sums over
/// domain data, and a screen that computes them owns a rule it cannot be trusted
/// with — the «Изучаю» number in particular is *not* the size of the learning pool,
/// and that distinction would be re-derived wrongly the first time someone edited
/// the widget.
///
/// Two streams rather than one because the record and the pools are stored apart
/// (`architecture.md` §3). Combining them is orchestration, which is what a use
/// case is for; extending a repository with a derived value would mix storage with
/// arithmetic.
@injectable
class WatchStats {
  const WatchStats({
    required WordPoolRepository pools,
    required StreakRepository streaks,
    required AnswerTallyRepository tally,
    required WordSourceRepository wordSource,
  }) : _pools = pools,
       _streaks = streaks,
       _tally = tally,
       _wordSource = wordSource;

  final WordPoolRepository _pools;
  final StreakRepository _streaks;
  final AnswerTallyRepository _tally;
  final WordSourceRepository _wordSource;

  Stream<VocabularyStats> call() async* {
    // Read once: the dictionary cannot change while the app runs, and the
    // repository caches it anyway. `total` travels inside the stats so that
    // "everything is learned" stays a question the domain answers.
    final int total = await _readTotal();
    yield* _stream(total);
  }

  Future<int> _readTotal() async {
    final Result<List<Word>> result = await _wordSource.loadAll();
    return switch (result) {
      Ok<List<Word>>(:final List<Word> value) => value.length,
      Err<List<Word>>() => 0,
    };
  }

  Stream<VocabularyStats> _stream(int total) {
    // Both repositories emit only on write, so a screen that just subscribed
    // would show nothing until the first answer. The current values are pushed
    // first, and everything after that comes from the streams.
    final Stream<PoolsSnapshot> pools = _pools.watch().transform(
      _startWith<PoolsSnapshot>(_readPools),
    );
    final Stream<Streak> streaks = _streaks.watch().transform(
      _startWith<Streak>(_readStreak),
    );
    final Stream<AnswerTally> tally = _tally.watch().transform(
      _startWith<AnswerTally>(_readTally),
    );

    return _combine(pools, streaks, tally, total);
  }

  Future<PoolsSnapshot> _readPools() async {
    final Result<PoolsSnapshot> result = await _pools.read();
    // Storage failures degrade to empty pools: the user is never shown a storage
    // error, and three zeros are the honest answer.
    return switch (result) {
      Ok<PoolsSnapshot>(:final PoolsSnapshot value) => value,
      Err<PoolsSnapshot>() => const PoolsSnapshot.empty(),
    };
  }

  Future<Streak> _readStreak() async {
    final Result<Streak> result = await _streaks.read();
    return switch (result) {
      Ok<Streak>(:final Streak value) => value,
      Err<Streak>() => const Streak.initial(),
    };
  }

  Future<AnswerTally> _readTally() async {
    final Result<AnswerTally> result = await _tally.read();
    return switch (result) {
      Ok<AnswerTally>(:final AnswerTally value) => value,
      Err<AnswerTally>() => const AnswerTally.empty(),
    };
  }

  /// Prepends the value of [initial] to a stream.
  static StreamTransformer<T, T> _startWith<T>(Future<T> Function() initial) {
    return StreamTransformer<T, T>.fromBind((Stream<T> source) async* {
      yield await initial();
      yield* source;
    });
  }

  static Stream<VocabularyStats> _combine(
    Stream<PoolsSnapshot> pools,
    Stream<Streak> streaks,
    Stream<AnswerTally> tally,
    int total,
  ) {
    final StreamController<VocabularyStats> controller =
        StreamController<VocabularyStats>();

    PoolsSnapshot? lastPools;
    Streak? lastStreak;
    AnswerTally? lastTally;
    late StreamSubscription<PoolsSnapshot> poolsSub;
    late StreamSubscription<Streak> streakSub;
    late StreamSubscription<AnswerTally> tallySub;

    void emit() {
      final PoolsSnapshot? snapshot = lastPools;
      final Streak? streak = lastStreak;
      final AnswerTally? answers = lastTally;
      // Waits for one value from every side: a half-filled screen would show a
      // record of zero next to real counts.
      if (snapshot == null || streak == null || answers == null) {
        return;
      }
      controller.add(
        VocabularyStats(
          learned: snapshot.idsIn(WordPool.learned).length,
          learning: LearningRules.countInProgress(snapshot.progressByWordId),
          currentStreak: streak.current,
          bestStreak: streak.best,
          correct: answers.correct,
          wrong: answers.wrong,
          total: total,
        ),
      );
    }

    controller.onListen = () {
      int finished = 0;
      // Closes once every side is done, so the controller cannot outlive its
      // sources — a stream nobody can close is a leak the analyzer is right about.
      void onDone() {
        finished++;
        if (finished == 3) {
          controller.close();
        }
      }

      poolsSub = pools.listen((PoolsSnapshot value) {
        lastPools = value;
        emit();
      }, onDone: onDone);
      streakSub = streaks.listen((Streak value) {
        lastStreak = value;
        emit();
      }, onDone: onDone);
      tallySub = tally.listen((AnswerTally value) {
        lastTally = value;
        emit();
      }, onDone: onDone);
    };
    controller.onCancel = () async {
      await poolsSub.cancel();
      await streakSub.cancel();
      await tallySub.cancel();
      await controller.close();
    };

    return controller.stream;
  }
}
