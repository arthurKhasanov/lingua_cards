/// What the user *claims* with a swipe.
///
/// Not the correctness of the answer: correctness is a verdict matching the
/// truth of the card, and that comparison lives in `learning_rules`. Right means
/// "the translation is correct", left means "it is false" —  a judgement about
/// the translation, never a rating of the answer.
enum Verdict {
  /// Swipe right.
  translationCorrect,

  /// Swipe left.
  translationFalse;

  /// The truth this verdict asserts, to be compared with the card.
  bool get claimsTranslationIsCorrect => this == Verdict.translationCorrect;
}
