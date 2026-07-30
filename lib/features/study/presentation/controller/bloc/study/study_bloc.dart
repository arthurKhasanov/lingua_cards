import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/failure.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/streak_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/restart_round.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/start_round.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/submit_answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/answer/answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

part 'study_event.dart';
part 'study_side_effect.dart';
part 'study_state.dart';

/// The round: cards, position, pips, per-word progress, result.
///
/// Owns no rules. Correctness, progress and pool moves are decided by
/// `vocabulary`; this bloc turns the answer it gets back into a state and one
/// side effect.
@injectable
class StudyBloc extends Bloc<StudyEvent, StudyState> {
  StudyBloc({
    required StartRound startRound,
    required RestartRound restartRound,
    required SubmitAnswer submitAnswer,
    required StreakRepository streaks,
    required WordPoolRepository pools,
  }) : _startRound = startRound,
       _restartRound = restartRound,
       _submitAnswer = submitAnswer,
       _streaks = streaks,
       _pools = pools,
       super(const StudyLoading()) {
    on<StudyStarted>(_onStarted, transformer: droppable());
    // droppable, so a second swipe while an answer is being written cannot be
    // counted twice (rule 1).
    on<StudyAnswerSubmitted>(_onAnswerSubmitted, transformer: droppable());
    on<StudyRoundRestarted>(_onRestarted, transformer: droppable());
  }

  final StartRound _startRound;
  final RestartRound _restartRound;
  final SubmitAnswer _submitAnswer;
  final StreakRepository _streaks;

  /// Read directly, not through a use case: pulling the current progress is plain
  /// reading, and `architecture.md` §4 keeps use cases for orchestration.
  final WordPoolRepository _pools;

  final StreamController<StudySideEffect> _effects =
      StreamController<StudySideEffect>.broadcast();

  /// One-shot feedback: the emoji alert and the confetti.
  ///
  /// A stream rather than a field in the state, because a flag would have to be
  /// cleared and would fire again on any rebuild.
  Stream<StudySideEffect> get effects => _effects.stream;

  /// Whether the previous answer of this round learned a word.
  ///
  /// Lives here and not in the domain: "confetti only for the first in a row" is
  /// a feedback policy, not a rule of learning, and the domain must keep reporting
  /// the fact every time (rule 9).
  bool _previousAnswerLearnedWord = false;

  Future<void> _onStarted(StudyStarted event, Emitter<StudyState> emit) async {
    emit(const StudyLoading());
    _previousAnswerLearnedWord = false;

    final Result<Round> result = await _startRound();
    switch (result) {
      case Ok<Round>(:final Round value):
        emit(
          StudyInProgress(
            round: value,
            progressByWordId: await _progressFor(value),
            streak: await _readStreak(),
          ),
        );
      case Err<Round>(:final Failure failure):
        emit(StudyFailure(failure: failure));
    }
  }

  Future<void> _onAnswerSubmitted(
    StudyAnswerSubmitted event,
    Emitter<StudyState> emit,
  ) async {
    final StudyState current = state;
    if (current is! StudyInProgress) {
      return;
    }
    final StudyCard? card = current.round.currentCard;
    if (card == null) {
      return;
    }

    final Result<Answer> result = await _submitAnswer(
      card: card,
      verdict: event.verdict,
    );
    if (result case Err<Answer>()) {
      // Storage refused; the answer itself is lost, the round goes on.
      return;
    }
    final Answer answer = (result as Ok<Answer>).value;

    // The fact arrives ready-made from the domain (rule 13). Nothing here
    // compares counters — that would put the threshold rule in two places.
    final Word? learnedWord = answer.learnedWord;
    final bool withConfetti =
        learnedWord != null && !_previousAnswerLearnedWord;
    _previousAnswerLearnedWord = learnedWord != null;

    _effects.add(
      StudyAnswerFeedbackEffect(
        isCorrect: answer.isCorrect,
        learnedWord: learnedWord,
        withConfetti: withConfetti,
      ),
    );

    final Round nextRound = current.round.withAnswer(answer);
    // Re-read rather than incremented here. `SubmitAnswer` has already written the
    // new value, and adding one in the bloc would put "a correct answer adds one,
    // a wrong one does not, and it stops at three" in a second place.
    final Map<String, int> progress = await _progressFor(nextRound);
    final Streak streak = await _readStreak();

    if (isClosed) {
      return;
    }

    if (nextRound.isFinished) {
      emit(
        StudyRoundResult(
          round: nextRound,
          progressByWordId: progress,
          streak: streak,
        ),
      );
      return;
    }

    emit(
      StudyInProgress(
        round: nextRound,
        progressByWordId: progress,
        streak: streak,
      ),
    );
  }

  Future<void> _onRestarted(
    StudyRoundRestarted event,
    Emitter<StudyState> emit,
  ) async {
    final StudyState current = state;
    if (current is! StudyRoundResult) {
      return;
    }

    final List<String> wordIds = current.round.cards
        .map((StudyCard card) => card.word.id)
        .toList(growable: false);

    emit(const StudyLoading());
    // The run of learned words starts over: the same word learned last round must
    // not suppress confetti in this one (rule 10).
    _previousAnswerLearnedWord = false;

    final Result<Round> result = await _restartRound(wordIds);
    switch (result) {
      case Ok<Round>(:final Round value):
        emit(
          StudyInProgress(
            round: value,
            // Rebuilt from current values, not from the snapshot the round
            // started with: a word learned last round shows three ticks.
            progressByWordId: await _progressFor(value),
            streak: await _readStreak(),
          ),
        );
      case Err<Round>(:final Failure failure):
        emit(StudyFailure(failure: failure));
    }
  }

  /// Current progress for every word of the round, straight from storage.
  ///
  /// Only the round's words: the map feeds the three ticks on a card, and carrying
  /// the other forty would make every state comparison heavier for nothing.
  Future<Map<String, int>> _progressFor(Round round) async {
    final Result<PoolsSnapshot> result = await _pools.read();
    final PoolsSnapshot snapshot = switch (result) {
      Ok<PoolsSnapshot>(:final PoolsSnapshot value) => value,
      // Storage refused: no ticks rather than no round.
      Err<PoolsSnapshot>() => const PoolsSnapshot.empty(),
    };

    return <String, int>{
      for (final StudyCard card in round.cards)
        card.word.id: snapshot.progressOf(card.word.id),
    };
  }

  Future<Streak> _readStreak() async {
    final Result<Streak> result = await _streaks.read();
    return switch (result) {
      Ok<Streak>(:final Streak value) => value,
      Err<Streak>() => const Streak.initial(),
    };
  }

  @override
  Future<void> close() async {
    await _effects.close();
    return super.close();
  }
}
