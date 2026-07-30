part of 'study_bloc.dart';

/// One-shot feedback. Delivered through a stream, never as a field in the state:
/// a flag would need clearing and would fire again on the next rebuild.
sealed class StudySideEffect extends Equatable {
  const StudySideEffect();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Everything one answer has to say, in **one** effect.
///
/// Separate "answer correct" and "word learned" effects would fire at the same
/// moment and give two overlapping plates (rule 8). One enriched effect gives one
/// plate: emoji always, «Слово выучено» when [learnedWord] is set.
final class StudyAnswerFeedbackEffect extends StudySideEffect {
  const StudyAnswerFeedbackEffect({
    required this.isCorrect,
    this.learnedWord,
    this.withConfetti = false,
  });

  final bool isCorrect;

  /// Non-null when *this* answer moved the word into the learned pool. Comes from
  /// the domain ready-made.
  final Word? learnedWord;

  /// Only the first learned word in a run gets fireworks; the plate shows either
  /// way (rule 9).
  final bool withConfetti;

  @override
  List<Object?> get props => [isCorrect, learnedWord, withConfetti];
}
