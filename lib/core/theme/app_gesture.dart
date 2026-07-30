/// Swipe mechanics of `design_tokens.md` §7 and the verdict signs of §9.
///
/// Not part of `ThemeData`: a threshold is not a look, it is behaviour, and it
/// must not change with the colour scheme. Not inside the gesture widget
/// either — the numbers come from the spec and belong where the spec can be
/// checked against them.
final class AppGesture {
  const AppGesture._();

  /// Travel that confirms an answer, **in points**.
  ///
  /// ⚠️ Not the spec's number. `product_spec.md` §6.5 asks for 0.30 of screen
  /// width — 112 pt on a 375 pt iPhone — and `flutter_card_swiper` cannot express
  /// it: its `threshold` is compared against the drag in points
  /// (`if (_cardAnimation.left.abs() > widget.threshold)`) and asserted to be
  /// **1..100**. The word "percentage" in the package's own docs describes the
  /// value it *reports*, not the value it takes.
  ///
  /// So the real ceiling is 100 pt, and 60 is the doubling the founder asked for
  /// on 2026-07-30: 30 pt was reached by accident of the same mix-up and made the
  /// card fly out at the smallest flick. Recorded as a deviation in
  /// `product_spec.md` §6.5 and §11.
  static const double swipeDistanceThresholdPt = 60;

  /// The package's hard ceiling for the above. Named so the next person to raise
  /// the threshold finds out why it stops here instead of guessing.
  static const double swipeThresholdCeilingPt = 100;

  /// Below this the touch is not a drag yet (HIG `drag-threshold`), pt.
  static const double dragStartThreshold = 8;

  /// Maximum card tilt at the threshold, degrees.
  static const double cardMaxTiltDeg = 12;

  /// Overlay alpha at the threshold.
  static const double overlayMaxAlpha = 0.85;

  /// Depth the overlay reaches at full tension, as a fraction of **screen**
  /// width: a third, not half (revised 2026-07-30). Half the screen stopped
  /// reading as an answer to the gesture and became a colour wash.
  static const double overlayWidthFactor = 0.33;

  // Verdict signs, §9. Vector `CupertinoIcons`, never emoji: an emoji ignores
  // the token colour, and this glyph has to fill with colour in sync with the
  // overlay.

  /// Sign size at rest and at the threshold, pt.
  static const double verdictSignSize = 32;
  static const double verdictSignSizeMax = 44;

  /// Inset from the card edge; vertically centred.
  static const double verdictSignInset = 12;

  /// Opacity at rest, of the pulled side and of the opposite one. Both signs
  /// are visible at rest and both are muted — they do not compete with the word.
  static const double verdictSignRestOpacity = 0.35;
  static const double verdictSignFadedOpacity = 0.12;

  /// Tension is **not** computed here.
  ///
  /// It comes from `flutter_card_swiper`, which reports the drag as a percentage
  /// of [swipeDistanceThresholdPt] and is the only thing that knows where the
  /// finger is. A second formula living here was dead code that described a
  /// mechanism the app does not use — removed 2026-07-30.
}
