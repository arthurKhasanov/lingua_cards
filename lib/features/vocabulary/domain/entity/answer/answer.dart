import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

/// The result of one answer, as the domain reports it upwards.
///
/// [learnedWord] is the whole reason this type exists: the fact that *this* answer
/// finished a word arrives from the domain ready-made. Nothing above recomputes it
/// by comparing counters — that would put the threshold rule in two places.
final class Answer extends Equatable {
  const Answer({
    required this.card,
    required this.verdict,
    required this.isCorrect,
    this.learnedWord,
  });

  final StudyCard card;

  /// What the user claimed with the swipe.
  final Verdict verdict;

  /// Whether that claim matched the truth of the card.
  final bool isCorrect;

  /// Non-null only when this very answer moved the word into the learned pool.
  ///
  /// Whether that also fires confetti is a feedback policy, not a learning rule:
  /// the domain reports the fact every time and lets the bloc decide.
  final Word? learnedWord;

  @override
  List<Object?> get props => [card, verdict, isCorrect, learnedWord];
}
