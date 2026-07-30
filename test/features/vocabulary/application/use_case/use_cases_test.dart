import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/restart_round.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/start_round.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/submit_answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/answer/answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/learning_rules.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/answer_tally/answer_tally.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

import '../../fake/fake_repositories.dart';

List<Word> _dictionary(int count) {
  return List<Word>.generate(
    count,
    (int i) => Word(id: 'w-$i', word: 'word-$i', translation: 'перевод-$i'),
  );
}

List<String> _ids(int from, int to) {
  return List<String>.generate(to - from, (int i) => 'w-${from + i}');
}

StudyCard _card(Word word, {required bool isTranslationCorrect}) {
  return StudyCard(
    word: word,
    proposedTranslation: isTranslationCorrect
        ? word.translation
        : 'чужой перевод',
    isTranslationCorrect: isTranslationCorrect,
  );
}

void main() {
  group('StartRound', () {
    test('tops up an empty learning pool and persists it', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{WordPool.unseen: _ids(0, 50)},
      );
      final StartRound startRound = StartRound(
        wordSource: FakeWordSourceRepository(_dictionary(50)),
        pools: pools,
        random: Random(42),
      );

      final Result<Round> result = await startRound();

      expect(result, isA<Ok<Round>>());
      expect((result as Ok<Round>).value.cards, hasLength(Round.size));
      // Written, not just held in memory: the next round must not be handed the
      // same fresh words again.
      expect(pools.saves, hasLength(1));
      expect(
        pools.saves.single.idsIn(WordPool.learning),
        hasLength(Round.size),
      );
      expect(pools.saves.single.idsIn(WordPool.unseen), hasLength(40));

      pools.dispose();
    });

    test('a partially filled pool is topped up to the round size', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learning: _ids(0, 7),
          WordPool.unseen: _ids(7, 50),
        },
      );
      final StartRound startRound = StartRound(
        wordSource: FakeWordSourceRepository(_dictionary(50)),
        pools: pools,
        random: Random(42),
      );

      final Result<Round> result = await startRound();

      expect((result as Ok<Round>).value.cards, hasLength(Round.size));
      expect(
        pools.saves.single.idsIn(WordPool.learning),
        hasLength(Round.size),
      );

      pools.dispose();
    });

    test(
      'everything learned gives NothingLeftToLearn, not an empty round',
      () async {
        final FakeWordPoolRepository pools = FakeWordPoolRepository(
          pools: <WordPool, List<String>>{WordPool.learned: _ids(0, 50)},
        );
        final StartRound startRound = StartRound(
          wordSource: FakeWordSourceRepository(_dictionary(50)),
          pools: pools,
          random: Random(42),
        );

        final Result<Round> result = await startRound();

        // Home turns this into «Все 50 слов выучены»; an empty round would have
        // shown a broken screen instead.
        expect(result, isA<Err<Round>>());
        expect(
          (result as Err<Round>).failure,
          isA<NothingLeftToLearnFailure>(),
        );

        pools.dispose();
      },
    );

    test('an exhausted unseen pool gives a shorter round', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learning: _ids(0, 4),
          WordPool.learned: _ids(4, 50),
        },
      );
      final StartRound startRound = StartRound(
        wordSource: FakeWordSourceRepository(_dictionary(50)),
        pools: pools,
        random: Random(42),
      );

      final Result<Round> result = await startRound();

      expect((result as Ok<Round>).value.cards, hasLength(4));

      pools.dispose();
    });

    test(
      'a storage failure still yields a round on the asset dictionary',
      () async {
        final FakeWordPoolRepository pools = FakeWordPoolRepository(
          readFailure: const VocabularyStorageFailure(),
        );
        final StartRound startRound = StartRound(
          wordSource: FakeWordSourceRepository(_dictionary(50)),
          pools: pools,
          random: Random(42),
        );

        final Result<Round> result = await startRound();

        // Degradation, not a crash: empty pools read as a first launch.
        expect(result, isA<Ok<Round>>());

        pools.dispose();
      },
    );

    test('an empty dictionary is a failure', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository();
      final StartRound startRound = StartRound(
        wordSource: FakeWordSourceRepository(<Word>[]),
        pools: pools,
        random: Random(42),
      );

      final Result<Round> result = await startRound();

      expect((result as Err<Round>).failure, isA<EmptyDictionaryFailure>());

      pools.dispose();
    });
  });

  group('SubmitAnswer', () {
    test('all four combinations of verdict and truth', () async {
      final List<Word> dictionary = _dictionary(3);

      for (final (bool truth, Verdict verdict, bool expected) combination
          in <(bool, Verdict, bool)>[
            (true, Verdict.translationCorrect, true),
            (true, Verdict.translationFalse, false),
            (false, Verdict.translationCorrect, false),
            (false, Verdict.translationFalse, true),
          ]) {
        final FakeWordPoolRepository pools = FakeWordPoolRepository();
        final FakeStreakRepository streaks = FakeStreakRepository();
        final SubmitAnswer submit = SubmitAnswer(
          pools: pools,
          streaks: streaks,
          tally: FakeAnswerTallyRepository(),
        );

        final Result<Answer> result = await submit(
          card: _card(dictionary.first, isTranslationCorrect: combination.$1),
          verdict: combination.$2,
        );

        expect((result as Ok<Answer>).value.isCorrect, combination.$3);

        pools.dispose();
        streaks.dispose();
      }
    });

    test('the third correct answer learns the word and reports it', () async {
      final List<Word> dictionary = _dictionary(3);
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learning: <String>['w-0'],
        },
        progress: <String, int>{'w-0': LearningRules.threshold - 1},
      );
      final FakeStreakRepository streaks = FakeStreakRepository();
      final SubmitAnswer submit = SubmitAnswer(pools: pools, streaks: streaks, tally: FakeAnswerTallyRepository());

      final Result<Answer> result = await submit(
        card: _card(dictionary.first, isTranslationCorrect: true),
        verdict: Verdict.translationCorrect,
      );

      final Answer answer = (result as Ok<Answer>).value;
      // The fact comes from the domain ready-made — the bloc never diffs counters.
      expect(answer.learnedWord, dictionary.first);
      expect(pools.snapshot.idsIn(WordPool.learned), <String>['w-0']);
      expect(pools.snapshot.idsIn(WordPool.learning), isEmpty);
      expect(pools.snapshot.progressOf('w-0'), LearningRules.threshold);

      pools.dispose();
      streaks.dispose();
    });

    test(
      'a wrong answer does not decrease progress and resets the streak',
      () async {
        final List<Word> dictionary = _dictionary(3);
        final FakeWordPoolRepository pools = FakeWordPoolRepository(
          pools: <WordPool, List<String>>{
            WordPool.learning: <String>['w-0'],
          },
          progress: <String, int>{'w-0': 2},
        );
        final FakeStreakRepository streaks = FakeStreakRepository(
          const Streak(current: 4, best: 6),
        );
        final SubmitAnswer submit = SubmitAnswer(
          pools: pools,
          streaks: streaks,
          tally: FakeAnswerTallyRepository(),
        );

        await submit(
          card: _card(dictionary.first, isTranslationCorrect: true),
          verdict: Verdict.translationFalse,
        );

        expect(pools.snapshot.progressOf('w-0'), 2);
        expect(streaks.streak.current, 0);
        expect(streaks.streak.best, 6);
        // Nothing changed in the pools, so nothing was written.
        expect(pools.saves, isEmpty);

        pools.dispose();
        streaks.dispose();
      },
    );

    test(
      'an answer on a learned word moves the streak, not the pools',
      () async {
        final List<Word> dictionary = _dictionary(3);
        final FakeWordPoolRepository pools = FakeWordPoolRepository(
          pools: <WordPool, List<String>>{
            WordPool.learned: <String>['w-0'],
          },
          progress: <String, int>{'w-0': LearningRules.threshold},
        );
        final FakeStreakRepository streaks = FakeStreakRepository();
        final SubmitAnswer submit = SubmitAnswer(
          pools: pools,
          streaks: streaks,
          tally: FakeAnswerTallyRepository(),
        );

        final Result<Answer> result = await submit(
          card: _card(dictionary.first, isTranslationCorrect: true),
          verdict: Verdict.translationCorrect,
        );

        // Rule 8, and the reason the alert must not fire again here.
        expect((result as Ok<Answer>).value.learnedWord, isNull);
        expect(pools.snapshot.idsIn(WordPool.learned), <String>['w-0']);
        expect(pools.saves, isEmpty);
        expect(streaks.streak.current, 1);

        pools.dispose();
        streaks.dispose();
      },
    );

    test('a failed write still returns the answer that was computed', () async {
      final List<Word> dictionary = _dictionary(3);
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learning: <String>['w-0'],
        },
        saveFailure: const VocabularyStorageFailure(),
      );
      final FakeStreakRepository streaks = FakeStreakRepository();
      final SubmitAnswer submit = SubmitAnswer(pools: pools, streaks: streaks, tally: FakeAnswerTallyRepository());

      final Result<Answer> result = await submit(
        card: _card(dictionary.first, isTranslationCorrect: true),
        verdict: Verdict.translationCorrect,
      );

      // The progress of this one answer is lost, the session is not.
      expect(result, isA<Ok<Answer>>());
      expect((result as Ok<Answer>).value.isCorrect, isTrue);

      pools.dispose();
      streaks.dispose();
    });

    test(
      'the streak grows on every correct answer regardless of pools',
      () async {
        final List<Word> dictionary = _dictionary(3);
        final FakeWordPoolRepository pools = FakeWordPoolRepository();
        final FakeStreakRepository streaks = FakeStreakRepository();
        final SubmitAnswer submit = SubmitAnswer(
          pools: pools,
          streaks: streaks,
          tally: FakeAnswerTallyRepository(),
        );

        for (final bool isCorrect in <bool>[true, true, false, true]) {
          await submit(
            card: _card(dictionary.first, isTranslationCorrect: true),
            verdict: isCorrect
                ? Verdict.translationCorrect
                : Verdict.translationFalse,
          );
        }

        expect(streaks.registered, <bool>[true, true, false, true]);
        expect(streaks.streak, const Streak(current: 1, best: 2));

        pools.dispose();
        streaks.dispose();
      },
    );
    test('counts every answer in the tally, learned words included', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository();
      final FakeStreakRepository streaks = FakeStreakRepository();
      final FakeAnswerTallyRepository tally = FakeAnswerTallyRepository();
      addTearDown(pools.dispose);
      addTearDown(streaks.dispose);
      addTearDown(tally.dispose);

      final SubmitAnswer submit = SubmitAnswer(
        pools: pools,
        streaks: streaks,
        tally: tally,
      );

      final List<Word> dictionary = _dictionary(2);
      await submit(
        card: _card(dictionary.first, isTranslationCorrect: true),
        verdict: Verdict.translationCorrect,
      );
      await submit(
        card: _card(dictionary.last, isTranslationCorrect: true),
        verdict: Verdict.translationFalse,
      );

      // The accuracy on home is computed from this, so an answer that skipped the
      // tally would make the percentage lie — including answers on words that are
      // already learned and move nothing else (rule 8).
      expect(tally.registered, <bool>[true, false]);
      expect(tally.tally, const AnswerTally(correct: 1, wrong: 1));
    });

  });

  group('RestartRound', () {
    test('replays the same words, including the ones just learned', () async {
      final List<Word> dictionary = _dictionary(50);
      final List<String> previousRound = _ids(0, Round.size);
      final RestartRound restart = RestartRound(
        wordSource: FakeWordSourceRepository(dictionary),
        random: Random(9),
      );

      final Result<Round> result = await restart(previousRound);

      final Round round = (result as Ok<Round>).value;
      expect(
        round.cards.map((StudyCard c) => c.word.id).toSet(),
        previousRound.toSet(),
      );
    });

    test('cannot touch the pools: it has no pool repository at all', () async {
      // Structural, not behavioural. `RestartRound`'s constructor takes a word
      // source and a Random — there is no argument through which a pool could be
      // written, so "restart must not consume fresh words" cannot be violated.
      final FakeWordPoolRepository pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learning: _ids(0, Round.size),
          WordPool.unseen: _ids(Round.size, 50),
        },
      );
      final PoolsSnapshot before = pools.snapshot;

      final RestartRound restart = RestartRound(
        wordSource: FakeWordSourceRepository(_dictionary(50)),
        random: Random(9),
      );
      await restart(_ids(0, Round.size));

      expect(pools.saves, isEmpty);
      expect(pools.snapshot, same(before));

      pools.dispose();
    });

    test('an empty word list is a failure, not an empty round', () async {
      final RestartRound restart = RestartRound(
        wordSource: FakeWordSourceRepository(_dictionary(50)),
        random: Random(9),
      );

      final Result<Round> result = await restart(<String>[]);

      expect((result as Err<Round>).failure, isA<EmptyDictionaryFailure>());
    });

    test('a source failure propagates', () async {
      final RestartRound restart = RestartRound(
        wordSource: FakeWordSourceRepository(
          <Word>[],
          failure: const VocabularyStorageFailure(),
        ),
        random: Random(9),
      );

      final Result<Round> result = await restart(_ids(0, Round.size));

      expect((result as Err<Round>).failure, isA<VocabularyStorageFailure>());
    });
  });
}
