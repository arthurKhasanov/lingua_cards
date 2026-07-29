import 'dart:math';

import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_source_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/round_builder.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// Starts a round: tops up the learning pool, then builds ten cards from it.
///
/// The top-up happens **here**, not in the bloc: it is a rule of the domain, and a
/// screen that could skip it would silently change what a round is.
@injectable
class StartRound {
  const StartRound({
    required WordSourceRepository wordSource,
    required WordPoolRepository pools,
    required Random random,
  }) : _wordSource = wordSource,
       _pools = pools,
       _random = random;

  final WordSourceRepository _wordSource;
  final WordPoolRepository _pools;
  final Random _random;

  static bool _isEmpty(PoolsSnapshot snapshot) {
    return WordPool.values.every(
      (WordPool pool) => snapshot.idsIn(pool).isEmpty,
    );
  }

  Future<Result<Round>> call() async {
    final Result<List<Word>> wordsResult = await _wordSource.loadAll();
    final List<Word> dictionary;
    switch (wordsResult) {
      case Ok<List<Word>>(:final List<Word> value):
        dictionary = value;
      case Err<List<Word>>(:final failure):
        return Err<Round>(failure);
    }

    if (dictionary.isEmpty) {
      return const Err<Round>(EmptyDictionaryFailure());
    }

    // A storage failure is not fatal: the round is built from the asset
    // dictionary anyway.
    final Result<PoolsSnapshot> poolsResult = await _pools.read();
    final PoolsSnapshot stored = switch (poolsResult) {
      Ok<PoolsSnapshot>(:final PoolsSnapshot value) => value,
      Err<PoolsSnapshot>() => const PoolsSnapshot.empty(),
    };

    // Pools with nothing in them at all mean one of two things: a first launch
    // before seeding, or storage that refused to answer. Both read the same way —
    // no word has been shown yet — and without this the use case would report
    // "nothing left to learn" on a full dictionary.
    final PoolsSnapshot snapshot = _isEmpty(stored)
        ? PoolsSnapshot(
            wordIdsByPool: <WordPool, List<String>>{
              WordPool.unseen: dictionary
                  .map((Word word) => word.id)
                  .toList(growable: false),
            },
            progressByWordId: stored.progressByWordId,
          )
        : stored;

    final List<String> learned = snapshot.idsIn(WordPool.learned);
    if (learned.length >= dictionary.length) {
      // Every word is done. Not an error the user should see as one: home turns
      // this into «Все 50 слов выучены».
      return const Err<Round>(NothingLeftToLearnFailure());
    }

    final TopUpResult topUp = RoundBuilder.topUpLearning(
      learning: snapshot.idsIn(WordPool.learning),
      unseen: snapshot.idsIn(WordPool.unseen),
      random: _random,
    );

    if (topUp.learning.isEmpty) {
      return const Err<Round>(NothingLeftToLearnFailure());
    }

    final PoolsSnapshot toPersist = PoolsSnapshot(
      wordIdsByPool: <WordPool, List<String>>{
        WordPool.unseen: topUp.unseen,
        WordPool.learning: topUp.learning,
        WordPool.learned: learned,
      },
      progressByWordId: snapshot.progressByWordId,
    );

    // Written before the round is handed out: a process killed mid-round must not
    // hand the same fresh words to the next round as if they were never seen.
    // A failed write is logged by the repository and does not abort the round.
    await _pools.save(toPersist);

    final Map<String, Word> byId = <String, Word>{
      for (final Word word in dictionary) word.id: word,
    };
    final List<Word> roundWords = topUp.learning
        .map((String id) => byId[id])
        .whereType<Word>()
        .toList(growable: false);

    if (roundWords.isEmpty) {
      // Pools reference ids the dictionary no longer has — a word was removed
      // from the asset. Nothing to show, and nothing worth pretending about.
      return const Err<Round>(EmptyDictionaryFailure());
    }

    return Ok<Round>(
      RoundBuilder.build(
        roundWords: roundWords,
        dictionary: dictionary,
        random: _random,
      ),
    );
  }
}
