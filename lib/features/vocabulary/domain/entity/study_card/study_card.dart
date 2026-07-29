import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

/// One showing of a word: the word, the translation proposed to the user, and
/// whether that proposal is true.
///
/// Lives for a single showing. The proposal is picked anew every time the card is
/// built, so the same word gives a different card in the next round.
final class StudyCard extends Equatable {
  const StudyCard({
    required this.word,
    required this.proposedTranslation,
    required this.isTranslationCorrect,
  });

  final Word word;

  /// What the user actually reads under the word.
  final String proposedTranslation;

  /// The truth of this card. Not visible to the user until they swipe.
  final bool isTranslationCorrect;

  /// Whether the user's judgement matched the truth of the card.
  ///
  /// This — and nothing else — is what "a correct answer" means: swiping right on
  /// a false translation is as wrong as swiping left on a true one.
  bool isAnsweredCorrectlyBy(Verdict verdict) {
    return verdict.claimsTranslationIsCorrect == isTranslationCorrect;
  }

  @override
  List<Object?> get props => [word, proposedTranslation, isTranslationCorrect];
}
