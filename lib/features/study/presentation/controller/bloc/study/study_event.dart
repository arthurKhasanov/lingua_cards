part of 'study_bloc.dart';

sealed class StudyEvent extends Equatable {
  const StudyEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Opens the round: tops up the learning pool and builds ten cards.
final class StudyStarted extends StudyEvent {
  const StudyStarted();
}

/// One answer. Carries what the user claimed, not whether they were right —
/// correctness is the domain's to decide.
final class StudyAnswerSubmitted extends StudyEvent {
  const StudyAnswerSubmitted(this.verdict);

  final Verdict verdict;

  @override
  List<Object?> get props => [verdict];
}

/// «Начать заново»: the same ten words, order and translations picked afresh.
final class StudyRoundRestarted extends StudyEvent {
  const StudyRoundRestarted();
}
