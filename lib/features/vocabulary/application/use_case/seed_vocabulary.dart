import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_source_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// Puts every word the app does not know yet into the unseen pool.
///
/// Not in the file map of `FEATURE.md` originally: it was added because seeding is
/// orchestration — it reads the dictionary through one repository and writes pools
/// through another — and a repository implementation is the wrong place for that.
///
/// Idempotent by construction: it works out which ids are missing from all three
/// pools and adds only those. That makes it safe to run on every launch, which is
/// also how a grown dictionary reaches an existing install — no version counter to
/// keep honest.
@injectable
class SeedVocabulary {
  const SeedVocabulary({
    required WordSourceRepository wordSource,
    required WordPoolRepository pools,
  }) : _wordSource = wordSource,
       _pools = pools;

  final WordSourceRepository _wordSource;
  final WordPoolRepository _pools;

  Future<Result<void>> call() async {
    final Result<List<Word>> wordsResult = await _wordSource.loadAll();
    final List<Word> dictionary;
    switch (wordsResult) {
      case Ok<List<Word>>(:final List<Word> value):
        dictionary = value;
      case Err<List<Word>>(:final failure):
        return Err<void>(failure);
    }

    final Result<PoolsSnapshot> poolsResult = await _pools.read();
    final PoolsSnapshot snapshot = switch (poolsResult) {
      Ok<PoolsSnapshot>(:final PoolsSnapshot value) => value,
      // Storage said no. Nothing to seed into, and nothing to be done about it:
      // `StartRound` treats empty pools as a first launch anyway.
      Err<PoolsSnapshot>() => const PoolsSnapshot.empty(),
    };

    final Set<String> known = <String>{
      for (final WordPool pool in WordPool.values) ...snapshot.idsIn(pool),
    };
    final List<String> fresh = dictionary
        .map((Word word) => word.id)
        .where((String id) => !known.contains(id))
        .toList(growable: false);

    if (fresh.isEmpty) {
      return const Ok<void>(null);
    }

    // Progress is keyed by UUID and is not touched here: a word added to the asset
    // arrives with zero progress, and the words already learned stay learned.
    return _pools.save(
      PoolsSnapshot(
        wordIdsByPool: <WordPool, List<String>>{
          for (final WordPool pool in WordPool.values)
            pool: snapshot.idsIn(pool),
          WordPool.unseen: <String>[
            ...snapshot.idsIn(WordPool.unseen),
            ...fresh,
          ],
        },
        progressByWordId: snapshot.progressByWordId,
      ),
    );
  }
}
