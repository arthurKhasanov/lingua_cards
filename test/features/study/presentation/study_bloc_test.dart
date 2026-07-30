import 'dart:math';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/restart_round.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/start_round.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/submit_answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/learning_rules.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

import '../../vocabulary/fake/fake_repositories.dart';

List<Word> _dictionary(int count) {
  return List<Word>.generate(
    count,
    (int i) => Word(id: 'w-$i', word: 'word-$i', translation: 'перевод-$i'),
  );
}

/// The verdict that is correct for the card currently on screen.
Verdict _correctVerdictFor(StudyBloc bloc) {
  final StudyCard card = bloc.state.round.currentCard!;
  return card.isTranslationCorrect
      ? Verdict.translationCorrect
      : Verdict.translationFalse;
}

Verdict _wrongVerdictFor(StudyBloc bloc) {
  final StudyCard card = bloc.state.round.currentCard!;
  return card.isTranslationCorrect
      ? Verdict.translationFalse
      : Verdict.translationCorrect;
}

void main() {
  late FakeWordSourceRepository source;
  late FakeWordPoolRepository pools;
  late FakeStreakRepository streaks;

  StudyBloc build() {
    return StudyBloc(
      startRound: StartRound(
        wordSource: source,
        pools: pools,
        random: Random(42),
      ),
      restartRound: RestartRound(wordSource: source, random: Random(7)),
      submitAnswer: SubmitAnswer(pools: pools, streaks: streaks, tally: FakeAnswerTallyRepository()),
      streaks: streaks,
      pools: pools,
    );
  }

  setUp(() {
    source = FakeWordSourceRepository(_dictionary(50));
    pools = FakeWordPoolRepository(
      pools: <WordPool, List<String>>{
        WordPool.unseen: List<String>.generate(50, (int i) => 'w-$i'),
      },
    );
    streaks = FakeStreakRepository();
  });

  tearDown(() {
    pools.dispose();
    streaks.dispose();
  });

  group('StudyBloc start', () {
    blocTest<StudyBloc, StudyState>(
      'builds a round of ten cards',
      build: build,
      act: (StudyBloc bloc) => bloc.add(const StudyStarted()),
      expect: () => <Matcher>[
        isA<StudyLoading>(),
        isA<StudyInProgress>().having(
          (StudyInProgress s) => s.round.cards.length,
          'cards',
          Round.size,
        ),
      ],
    );

    blocTest<StudyBloc, StudyState>(
      'reports "nothing left to learn" instead of an empty round',
      setUp: () {
        pools = FakeWordPoolRepository(
          pools: <WordPool, List<String>>{
            WordPool.learned: List<String>.generate(50, (int i) => 'w-$i'),
          },
        );
      },
      build: build,
      act: (StudyBloc bloc) => bloc.add(const StudyStarted()),
      expect: () => <Matcher>[
        isA<StudyLoading>(),
        isA<StudyFailure>().having(
          (StudyFailure s) => s.failure,
          'failure',
          isA<NothingLeftToLearnFailure>(),
        ),
      ],
    );
  });

  group('StudyBloc answers', () {
    test('a correct answer advances the position and the streak', () async {
      final StudyBloc bloc = build();
      bloc.add(const StudyStarted());
      await bloc.stream.firstWhere((StudyState s) => s is StudyInProgress);

      bloc.add(StudyAnswerSubmitted(_correctVerdictFor(bloc)));
      await bloc.stream.firstWhere(
        (StudyState s) => s is StudyInProgress && s.round.position == 1,
      );

      expect(bloc.state.round.correctCount, 1);
      expect(bloc.state.streak.current, 1);

      await bloc.close();
    });

    test('a wrong answer resets the streak but keeps the record', () async {
      final StudyBloc bloc = build();
      bloc.add(const StudyStarted());
      await bloc.stream.firstWhere((StudyState s) => s is StudyInProgress);

      bloc.add(StudyAnswerSubmitted(_correctVerdictFor(bloc)));
      await bloc.stream.firstWhere((StudyState s) => s.round.position == 1);
      bloc.add(StudyAnswerSubmitted(_wrongVerdictFor(bloc)));
      await bloc.stream.firstWhere((StudyState s) => s.round.position == 2);

      expect(bloc.state.streak.current, 0);
      expect(bloc.state.streak.best, 1);
      expect(bloc.state.round.correctCount, 1);

      await bloc.close();
    });

    test(
      'progress is read back from storage, never incremented here',
      () async {
        final StudyBloc bloc = build();
        bloc.add(const StudyStarted());
        await bloc.stream.firstWhere((StudyState s) => s is StudyInProgress);

        final String wordId = bloc.state.round.currentCard!.word.id;
        bloc.add(StudyAnswerSubmitted(_correctVerdictFor(bloc)));
        await bloc.stream.firstWhere((StudyState s) => s.round.position == 1);

        // The value in the state and the value in the box are the same value,
        // because the bloc did not compute one of its own.
        expect(bloc.state.progressByWordId[wordId], 1);
        expect(pools.snapshot.progressOf(wordId), 1);

        await bloc.close();
      },
    );

    test('the tenth answer ends the round', () async {
      final StudyBloc bloc = build();
      bloc.add(const StudyStarted());
      await bloc.stream.firstWhere((StudyState s) => s is StudyInProgress);

      for (int i = 0; i < Round.size; i++) {
        bloc.add(StudyAnswerSubmitted(_correctVerdictFor(bloc)));
        await bloc.stream.firstWhere(
          (StudyState s) => s.round.position == i + 1,
        );
      }

      expect(bloc.state, isA<StudyRoundResult>());
      expect(bloc.state.round.correctCount, Round.size);
      expect(bloc.state.round.accuracyPercent, 100);

      await bloc.close();
    });
  });

  group('StudyBloc feedback effects', () {
    test('one effect per answer, carrying the learned word', () async {
      // A word one correct answer short of the threshold: this answer learns it.
      pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learning: <String>['w-0'],
          WordPool.unseen: List<String>.generate(49, (int i) => 'w-${i + 1}'),
        },
        progress: <String, int>{'w-0': LearningRules.threshold - 1},
      );
      final StudyBloc bloc = build();
      final List<StudyAnswerFeedbackEffect> effects =
          <StudyAnswerFeedbackEffect>[];
      bloc.effects.listen((StudySideEffect e) {
        effects.add(e as StudyAnswerFeedbackEffect);
      });

      bloc.add(const StudyStarted());
      await bloc.stream.firstWhere((StudyState s) => s is StudyInProgress);

      // Answer cards until the pre-learned word comes up.
      while (bloc.state.round.currentCard!.word.id != 'w-0') {
        bloc.add(StudyAnswerSubmitted(_wrongVerdictFor(bloc)));
        final int next = bloc.state.round.position + 1;
        await bloc.stream.firstWhere(
          (StudyState s) => s.round.position == next,
        );
      }

      final int before = effects.length;
      bloc.add(StudyAnswerSubmitted(_correctVerdictFor(bloc)));
      final int next = bloc.state.round.position + 1;
      await bloc.stream.firstWhere((StudyState s) => s.round.position == next);

      // Exactly one effect, not two overlapping plates (rule 8).
      expect(effects.length, before + 1);
      expect(effects.last.learnedWord?.id, 'w-0');
      expect(effects.last.isCorrect, isTrue);
      // First in the run, so the fireworks are allowed (rule 9).
      expect(effects.last.withConfetti, isTrue);

      await bloc.close();
    });

    test('confetti only for the first learned word in a row', () async {
      // Two words one answer short of the threshold: both will be learned, back
      // to back.
      pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learning: <String>['w-0', 'w-1'],
        },
        progress: <String, int>{
          'w-0': LearningRules.threshold - 1,
          'w-1': LearningRules.threshold - 1,
        },
      );
      source = FakeWordSourceRepository(_dictionary(2));
      final StudyBloc bloc = build();
      final List<StudyAnswerFeedbackEffect> effects =
          <StudyAnswerFeedbackEffect>[];
      bloc.effects.listen((StudySideEffect e) {
        effects.add(e as StudyAnswerFeedbackEffect);
      });

      bloc.add(const StudyStarted());
      await bloc.stream.firstWhere((StudyState s) => s is StudyInProgress);

      for (int i = 0; i < 2; i++) {
        bloc.add(StudyAnswerSubmitted(_correctVerdictFor(bloc)));
        await bloc.stream.firstWhere(
          (StudyState s) => s.round.position == i + 1,
        );
      }

      expect(effects, hasLength(2));
      expect(
        effects.every((StudyAnswerFeedbackEffect e) => e.learnedWord != null),
        isTrue,
      );
      // The plate shows for both, the fireworks only for the first: ten fireworks
      // a round would devalue the effect (`product_spec.md` §7.4).
      expect(effects.first.withConfetti, isTrue);
      expect(effects.last.withConfetti, isFalse);

      await bloc.close();
    });
  });

  group('StudyBloc restart', () {
    test('replays the same words and resets the confetti run', () async {
      source = FakeWordSourceRepository(_dictionary(10));
      pools = FakeWordPoolRepository(
        pools: <WordPool, List<String>>{
          WordPool.learning: List<String>.generate(10, (int i) => 'w-$i'),
        },
      );
      final StudyBloc bloc = build();

      bloc.add(const StudyStarted());
      await bloc.stream.firstWhere((StudyState s) => s is StudyInProgress);
      final Set<String> firstRound = bloc.state.round.cards
          .map((StudyCard c) => c.word.id)
          .toSet();

      for (int i = 0; i < Round.size; i++) {
        bloc.add(StudyAnswerSubmitted(_correctVerdictFor(bloc)));
        await bloc.stream.firstWhere(
          (StudyState s) => s.round.position == i + 1,
        );
      }
      expect(bloc.state, isA<StudyRoundResult>());

      bloc.add(const StudyRoundRestarted());
      await bloc.stream.firstWhere((StudyState s) => s is StudyInProgress);

      // Same ten words, including any that became learned along the way (rule 12).
      expect(
        bloc.state.round.cards.map((StudyCard c) => c.word.id).toSet(),
        firstRound,
      );
      expect(bloc.state.round.position, 0);

      await bloc.close();
    });
  });
}
