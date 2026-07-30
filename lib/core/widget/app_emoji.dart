/// The emoji both screens draw: the verdict signs and the streak flame.
///
/// In `core` because home and study both use the flame — the deck's face card and
/// the streak chip — and neither feature may import the other's `presentation`
/// (`architecture.md` §2). The alert's emoji stay inside `study`: those are a
/// content list from `content.md`, not a shared symbol.
///
/// **Emoji, not `CupertinoIcons`** *(revision 2026-07-30, founder's call —
/// reverses `decisions_current.md` §8)*. The price is named where it is paid, in
/// `VerdictSign`: an emoji ignores the token colour, so the sign no longer fills
/// with `verdictTrue`/`verdictFalse` as the card is dragged. It still grows and
/// fades in with the same `t`.
final class AppEmoji {
  const AppEmoji._();

  /// «The translation is correct» — the right edge.
  static const String thumbsUp = '👍';

  /// «The translation is false» — the left edge.
  static const String thumbsDown = '👎';

  /// Streak: the chip on the study screen and the deck's face card.
  static const String flame = '🔥';
}
