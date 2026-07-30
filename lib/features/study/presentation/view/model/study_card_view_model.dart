import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word_progress/word_progress.dart';

/// What the card widget draws. Formatting only.
final class StudyCardViewModel extends Equatable {
  const StudyCardViewModel({
    required this.word,
    required this.proposedTranslation,
    required this.filledTicks,
  });

  factory StudyCardViewModel.of(
    StudyCard card,
    Map<String, int> progressByWordId,
  ) {
    return StudyCardViewModel(
      word: card.word.word,
      proposedTranslation: card.proposedTranslation,
      filledTicks: progressByWordId[card.word.id] ?? 0,
    );
  }

  /// The English word — what the user knows.
  final String word;

  /// The translation offered for judgement — what the user evaluates.
  final String proposedTranslation;

  /// Filled ticks, 0..[totalTicks]. Correct answers only; a wrong answer never
  /// takes one away, and there is no red on the card.
  final int filledTicks;

  static const int totalTicks = WordProgress.threshold;

  @override
  List<Object?> get props => [word, proposedTranslation, filledTicks];
}
