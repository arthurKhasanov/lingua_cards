import 'dart:math';

/// Emoji for the answer plate, from `content.md`.
///
/// **Emoji on purpose**, unlike the verdict signs which are vector glyphs: here we
/// need tone, not a colour we can control, and replacing them with icons would
/// lose the "surprise, not judgement" register.
///
/// Neither set contains 👍 or 👎 — those two mean *judgement about the
/// translation*, and one symbol cannot mean both that and the correctness of an
/// answer (rule 7).
final class AlertEmoji {
  const AlertEmoji._();

  static const List<String> correct = <String>['🎯', '👏', '✨', '💪'];

  /// Surprise, never reproach: the user got a word wrong in a drill, they did not
  /// misbehave. No 😢, no crosses (`content.md`).
  static const List<String> wrong = <String>['😮', '🙈', '😳', '🤨'];

  /// Picks one at random so repetition does not wear out.
  ///
  /// `Random` is not injected here, unlike in the domain: this randomness decorates
  /// feedback and no rule depends on it, so there is nothing to make testable.
  static String forAnswer({required bool isCorrect, Random? random}) {
    final List<String> set = isCorrect ? correct : wrong;
    return set[(random ?? Random()).nextInt(set.length)];
  }
}
