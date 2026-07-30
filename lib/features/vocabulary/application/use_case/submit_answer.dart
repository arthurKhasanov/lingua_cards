import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/answer_tally_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/streak_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/answer/answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word_progress/word_progress.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/learning_rules.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// One answer: compare, advance progress, move the pool, update the streak, write.
///
/// All of it in one call, because a process killed between two of those steps must
/// not leave a word with learned progress sitting in the learning pool.
///
/// Returns [Answer] with `learnedWord` already filled in when *this* answer
/// finished the word. Nothing above recomputes that by diffing counters: the
/// threshold rule stays in one place, and the alert cannot fire for a word learned
/// two rounds ago.
@injectable
class SubmitAnswer {
  const SubmitAnswer({
    required WordPoolRepository pools,
    required StreakRepository streaks,
    required AnswerTallyRepository tally,
  }) : _pools = pools,
       _streaks = streaks,
       _tally = tally;

  final WordPoolRepository _pools;
  final StreakRepository _streaks;
  final AnswerTallyRepository _tally;

  Future<Result<Answer>> call({
    required StudyCard card,
    required Verdict verdict,
  }) async {
    final bool isCorrect = LearningRules.isAnswerCorrect(card, verdict);

    // Both counters move on every answer, including answers on learned words:
    // rule 7 knows nothing about pools. The tally is what home's accuracy is
    // computed from, so an answer that skipped it would make the percentage lie.
    await _streaks.registerAnswer(isCorrect: isCorrect);
    await _tally.registerAnswer(isCorrect: isCorrect);

    final Result<PoolsSnapshot> poolsResult = await _pools.read();
    final PoolsSnapshot snapshot = switch (poolsResult) {
      Ok<PoolsSnapshot>(:final PoolsSnapshot value) => value,
      Err<PoolsSnapshot>() => const PoolsSnapshot.empty(),
    };

    final String wordId = card.word.id;
    final WordProgress before = WordProgress(
      wordId: wordId,
      correctCount: snapshot.progressOf(wordId),
    );
    final WordProgress after = LearningRules.nextProgress(
      before,
      isCorrect: isCorrect,
    );

    // Nothing changed: a wrong answer, or an answer on an already learned word.
    // Rule 8 — the streak moved, the pools and the progress did not.
    if (after == before) {
      return Ok<Answer>(
        Answer(card: card, verdict: verdict, isCorrect: isCorrect),
      );
    }

    final bool justLearned = LearningRules.didJustLearn(before, after);

    await _pools.save(
      _movedSnapshot(
        snapshot: snapshot,
        wordId: wordId,
        progress: after,
        justLearned: justLearned,
      ),
    );

    return Ok<Answer>(
      Answer(
        card: card,
        verdict: verdict,
        isCorrect: isCorrect,
        learnedWord: justLearned ? card.word : null,
      ),
    );
  }

  /// Pools and progress after this answer.
  ///
  /// A word stays in `learning` until it is learned, and then moves once. It is
  /// removed from every other pool on the way, so a bug upstream that duplicated
  /// an id cannot survive an answer.
  PoolsSnapshot _movedSnapshot({
    required PoolsSnapshot snapshot,
    required String wordId,
    required WordProgress progress,
    required bool justLearned,
  }) {
    final WordPool destination = justLearned
        ? WordPool.learned
        : WordPool.learning;

    final Map<WordPool, List<String>> pools = <WordPool, List<String>>{
      for (final WordPool pool in WordPool.values)
        pool: snapshot
            .idsIn(pool)
            .where((String id) => id != wordId)
            .toList(growable: false),
    };
    pools[destination] = <String>[...pools[destination]!, wordId];

    return PoolsSnapshot(
      wordIdsByPool: pools,
      progressByWordId: <String, int>{
        ...snapshot.progressByWordId,
        wordId: progress.correctCount,
      },
    );
  }
}
