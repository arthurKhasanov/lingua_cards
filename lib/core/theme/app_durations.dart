import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// A duration and the curve that belongs to it.
///
/// One token, not two fields: `cardFlyOut` without `easeOutCubic` is half a
/// token, and the halves drift apart the moment someone reuses only one of them
/// (`02_design/handoffs/TO_engineering.md`).
@immutable
final class AppMotion {
  const AppMotion(this.duration, this.curve);

  final Duration duration;
  final Curve curve;
}

/// Durations and curves of `design_tokens.md` §6.
///
/// What each of these switches off under reduced motion is a per-screen rule
/// and lives in the feature tasks; the table itself is §6 of the same file.
final class AppDurations {
  const AppDurations._();

  /// Press: scale → [pressScale].
  static const AppMotion pressFeedback = AppMotion(
    Duration(milliseconds: 100),
    Curves.easeOut,
  );

  /// Glyph appearing, colour change.
  static const AppMotion fast = AppMotion(
    Duration(milliseconds: 180),
    Curves.easeOut,
  );

  /// State change, crossfade.
  static const AppMotion normal = AppMotion(
    Duration(milliseconds: 250),
    Curves.easeOutCubic,
  );

  /// Round pip filling with colour.
  static const AppMotion pipFill = AppMotion(
    Duration(milliseconds: 160),
    Curves.easeOut,
  );

  /// Card flying off the edge.
  static const AppMotion cardFlyOut = AppMotion(
    Duration(milliseconds: 280),
    Curves.easeOutCubic,
  );

  /// Card returning after a gesture that did not reach the threshold.
  ///
  /// A spring, not a curve: a curve makes the gesture feel dead. Mass 1 is the
  /// Flutter default and is not a design value.
  static const SpringDescription cardSnapBack = SpringDescription(
    mass: 1,
    stiffness: 500,
    damping: 30,
  );

  /// Alert plate appearing.
  static const AppMotion alertIn = AppMotion(
    Duration(milliseconds: 220),
    Curves.easeOut,
  );

  /// Alert plate holding. No curve — nothing moves.
  static const Duration alertHold = Duration(milliseconds: 1400);

  /// Alert plate leaving: ~65% of the entry, so it does not overstay.
  static const AppMotion alertOut = AppMotion(
    Duration(milliseconds: 150),
    Curves.easeIn,
  );

  /// Deck lift = the transition to study. One movement, not two.
  static const AppMotion deckLift = AppMotion(
    Duration(milliseconds: 420),
    Curves.easeInOutCubic,
  );

  /// The cards behind the top one jumping up.
  ///
  /// An invitation to the gesture, not feedback to it — which is why it is the
  /// cards behind that move and never the top one carrying the caption.
  static const AppMotion deckNudgeRise = AppMotion(
    Duration(milliseconds: 360),
    Curves.easeOut,
  );

  /// The same cards landing back, with a bounce.
  ///
  /// Longer than the rise and with `bounceOut` rather than a symmetric ease: a
  /// jump that returns exactly the way it left reads as a slide, not a bounce.
  static const AppMotion deckNudgeSettle = AppMotion(
    Duration(milliseconds: 620),
    Curves.bounceOut,
  );

  /// How often the nudge repeats: one movement, then stillness.
  ///
  /// Long on purpose. A stack that bounces continuously stops being an invitation
  /// and becomes something to ignore.
  static const Duration deckNudgeCycle = Duration(milliseconds: 2600);

  /// Home numbers counting up from zero.
  static const AppMotion counterRollUp = AppMotion(
    Duration(milliseconds: 900),
    Curves.easeOutCubic,
  );

  /// Result ring filling.
  static const AppMotion ringFill = AppMotion(
    Duration(milliseconds: 700),
    Curves.easeOutCubic,
  );

  /// Confetti flight. No curve — the package drives its own physics.
  static const Duration confetti = Duration(milliseconds: 1800);

  /// Streak bumping when it grows.
  static const AppMotion streakBump = AppMotion(
    Duration(milliseconds: 200),
    Curves.easeOutBack,
  );

  /// Streak bumping when the growth *is* a new record.
  ///
  /// Every correct answer past the old best raises the record, so this fires on a
  /// run rather than once — which is why it is elastic and slow enough to be a
  /// different event, and not so long that two answers in a row collide.
  static const AppMotion streakRecordBump = AppMotion(
    Duration(milliseconds: 520),
    Curves.elasticOut,
  );

  /// Scale the streak number grows to. Ordinary growth and a record differ in
  /// amplitude and curve, not in kind — the record is the same gesture, louder.
  static const double streakBumpScale = 1.15;
  static const double streakRecordBumpScale = 1.4;

  /// Crossfade that replaces [deckLift] when the system asks for less motion.
  static const AppMotion deckLiftReduced = AppMotion(
    Duration(milliseconds: 150),
    Curves.easeOut,
  );

  /// Scale a pressed element shrinks to. Press changes scale and opacity only —
  /// layout bounds do not move.
  static const double pressScale = 0.96;

  /// Scale a screen shrinks to while another one is pushed over it.
  ///
  /// Deliberately shallow: the card flying out of the screen is what the eye
  /// follows, and a screen that zooms away steals that attention instead of
  /// yielding it (`design_tokens.md` §6).
  static const double screenRecedeScale = 0.94;
}
