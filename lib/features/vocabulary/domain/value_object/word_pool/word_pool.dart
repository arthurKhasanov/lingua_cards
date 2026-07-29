/// Which of the three pools a word sits in. A word is in exactly one.
///
/// Movement is forward only: `unseen` → `learning` → `learned`. Unlearning does
/// not exist, and the enum offers no way to express it — [next] is the only
/// transition, and there is no `previous`.
enum WordPool {
  /// Never shown yet.
  unseen,

  /// In progress: 1..2 correct answers, or picked up by a top-up.
  learning,

  /// Reached the threshold. Answers on these words still move the streak.
  learned;

  /// The pool that follows this one, or `null` at the end of the road.
  WordPool? get next => switch (this) {
    WordPool.unseen => WordPool.learning,
    WordPool.learning => WordPool.learned,
    WordPool.learned => null,
  };
}
