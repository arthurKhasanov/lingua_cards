import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// A snapshot of everything the pools know: which words are where, and how far
/// each one has got.
final class PoolsSnapshot {
  const PoolsSnapshot({
    required this.wordIdsByPool,
    required this.progressByWordId,
  });

  const PoolsSnapshot.empty()
    : wordIdsByPool = const <WordPool, List<String>>{},
      progressByWordId = const <String, int>{};

  final Map<WordPool, List<String>> wordIdsByPool;

  /// Correct answers per word id. A word missing from the map has progress 0.
  final Map<String, int> progressByWordId;

  List<String> idsIn(WordPool pool) => wordIdsByPool[pool] ?? const <String>[];

  int progressOf(String wordId) => progressByWordId[wordId] ?? 0;
}

/// The three pools and the per-word progress.
///
/// Reads come as a [Stream] rather than a one-off future because home has to show
/// current numbers no matter where the user came from: `study` writes, `home`
/// watches, and neither module knows about the other (`architecture.md` §3). A
/// future leaderboard subscribes to the same stream without touching either.
abstract interface class WordPoolRepository {
  /// Emits on every write. Broadcast: home and study both listen.
  Stream<PoolsSnapshot> watch();

  Future<Result<PoolsSnapshot>> read();

  /// Persists pools and progress together.
  ///
  /// One call, not three: the pool move and the progress bump belong to the same
  /// answer, and a process killed between two writes must not leave a word in
  /// `learning` with a learned progress.
  Future<Result<void>> save(PoolsSnapshot snapshot);
}
