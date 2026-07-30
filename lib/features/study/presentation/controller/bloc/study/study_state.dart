part of 'study_bloc.dart';

/// Data every state shares, so a widget reads `state.round` without a `switch`.
sealed class StudyState extends Equatable {
  const StudyState({
    required this.round,
    required this.progressByWordId,
    required this.streak,
  });

  final Round round;

  /// Correct answers per word id — the three ticks on the card are drawn from
  /// this, not recomputed in the widget.
  final Map<String, int> progressByWordId;

  final Streak streak;

  @override
  List<Object?> get props => [round, progressByWordId, streak];
}

/// Between opening the screen and the round being ready.
///
/// Not a spinner: the round comes from a local box with an asset fallback, and
/// `product_spec.md` §6.4 says there is no loading state on this screen.
final class StudyLoading extends StudyState {
  const StudyLoading()
    : super(
        round: const Round(cards: <StudyCard>[]),
        progressByWordId: const <String, int>{},
        streak: const Streak.initial(),
      );
}

/// Cards left to answer.
final class StudyInProgress extends StudyState {
  const StudyInProgress({
    required super.round,
    required super.progressByWordId,
    required super.streak,
  });
}

/// Round over. Shown on the same screen, with the pips still visible (rule 11).
final class StudyRoundResult extends StudyState {
  const StudyRoundResult({
    required super.round,
    required super.progressByWordId,
    required super.streak,
  });
}

/// Nothing to study, or the dictionary could not be read.
///
/// The user sees a message, never a storage error: `NothingLeftToLearnFailure`
/// means every word is learned, which is the good ending.
final class StudyFailure extends StudyState {
  const StudyFailure({required this.failure})
    : super(
        round: const Round(cards: <StudyCard>[]),
        progressByWordId: const <String, int>{},
        streak: const Streak.initial(),
      );

  final Failure failure;

  @override
  List<Object?> get props => [failure, ...super.props];
}
