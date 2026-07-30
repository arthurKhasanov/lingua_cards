/// Spacing scale of `design_tokens.md` §3, base 4 pt, plus the derived sizes.
///
/// Vertical rhythm between hierarchy levels: [sm] inside a block, [lg] between
/// blocks, [xxl] between sections.
final class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Horizontal inset of both screens.
  static const double screenPaddingH = 20;

  /// Inner padding of the card.
  static const double cardPadding = 24;

  /// Minimum tap area (`product_spec.md` §13).
  static const double minTapTarget = 44;

  /// «Начать заново», «Готово» — margin over [minTapTarget] on purpose.
  static const double buttonHeight = 50;

  /// Round result ring.
  static const double ringDiameter = 160;
  static const double ringStroke = 14;

  /// 3:4 — study card and the top card of the deck.
  static const double cardAspectRatio = 0.75;

  /// Width of the card behind the face one, as a fraction of it.
  ///
  /// Shared by the home deck and the round's stack: the second card of a deck the
  /// user tapped must not change size on the next screen. Horizontal only on home
  /// — a 447 pt card shrunk on both axes loses more height than the 8 pt it is
  /// offset by, and the stack collapses into one card (`screens.md` §1.2).
  static const double deckBackCardScale = 0.96;

  // Indicators, §8. Two things that must never read as one: a round pip is a
  // circle with no glyph, a word tick is a rounded square with a checkmark.

  /// Round pip: one per card of the round, up to 10.
  static const double pipSize = 8;
  static const double pipGap = 6;

  /// Word tick: always 3, on the card.
  static const double tickSize = 18;
  static const double tickGap = 6;

  /// Checkmark inside a filled tick.
  static const double tickGlyphSize = 12;

  /// Outline width of an empty indicator. The tick outline is heavier than the
  /// pip outline — part of what tells them apart (§8).
  static const double pipBorderWidth = 1;
  static const double tickBorderWidth = 1.5;
}
