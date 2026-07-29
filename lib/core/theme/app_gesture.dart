/// Swipe mechanics of `design_tokens.md` §7 and the verdict signs of §9.
///
/// Not part of `ThemeData`: a threshold is not a look, it is behaviour, and it
/// must not change with the colour scheme. Not inside the gesture widget
/// either — the numbers come from the spec and belong where the spec can be
/// checked against them.
final class AppGesture {
  const AppGesture._();

  /// Fraction of screen width the card must travel to confirm an answer.
  static const double swipeDistanceThreshold = 0.30;

  /// Fling speed that confirms an answer regardless of distance, px/s.
  /// Distance **or** velocity — either one is enough.
  static const double swipeVelocityThreshold = 600;

  /// Below this the touch is not a drag yet (HIG `drag-threshold`), pt.
  static const double dragStartThreshold = 8;

  /// Maximum card tilt at the threshold, degrees.
  static const double cardMaxTiltDeg = 12;

  /// Overlay alpha at the threshold.
  static const double overlayMaxAlpha = 0.85;

  /// Overlay width as a fraction of card width, edge → centre.
  static const double overlayWidthFactor = 0.55;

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

  /// Tension progress: `clamp(|dx| / swipeDistanceThreshold, 0, 1)`.
  ///
  /// The single source for tilt, overlay alpha and sign growth. They reach their
  /// maximum exactly at the threshold **because** all three are computed from
  /// this one value (§7, `product_spec.md` §7.2). Colour at rest is
  /// `textSecondary`; it is a scheme colour, so it lives in [AppColors].
  static double tension(double dx, double screenWidth) {
    final double threshold = screenWidth * swipeDistanceThreshold;
    if (threshold <= 0) {
      return 0;
    }
    return (dx.abs() / threshold).clamp(0, 1);
  }
}
