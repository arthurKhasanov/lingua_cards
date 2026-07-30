import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';

/// The round result: what the ring and the two lines inside it show.
final class RoundResultViewModel extends Equatable {
  const RoundResultViewModel({
    required this.correct,
    required this.total,
    required this.accuracyPercent,
  });

  factory RoundResultViewModel.of(Round round) {
    return RoundResultViewModel(
      correct: round.correctCount,
      // The round's own length, not `Round.size`: a round can be shorter when the
      // unseen pool ran out, and then it is «N из 7».
      total: round.cards.length,
      accuracyPercent: round.accuracyPercent,
    );
  }

  final int correct;
  final int total;
  final int accuracyPercent;

  /// How much of the ring is filled, 0..1.
  ///
  /// The ring shows the share of correct answers, so the unfilled part stays the
  /// track — there is no red in it. Red belongs to the pips, where it is tied to a
  /// specific card (`screens.md` §2.6).
  double get ringFraction => total == 0 ? 0 : correct / total;

  @override
  List<Object?> get props => [correct, total, accuracyPercent];
}
