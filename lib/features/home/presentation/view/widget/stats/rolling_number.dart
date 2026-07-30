import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';

/// A number that counts up from zero when it appears.
///
/// Roll-up runs on every appearance of the screen, including the return from a
/// round (rule 4) — the widget is rebuilt from scratch each time the route is
/// pushed, so no extra bookkeeping is needed.
///
/// Under reduced motion the final value is there on the very first frame: this is
/// decoration, and decoration is what that setting switches off
/// (`design_tokens.md` §6).
class RollingNumber extends StatelessWidget {
  const RollingNumber({
    required this.value,
    required this.style,
    this.animate = true,
    super.key,
  });

  final int value;
  final TextStyle style;

  /// False on the first run: counting up to zero animates nothing.
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate || context.reduceMotion) {
      return Text('$value', style: style);
    }

    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: AppDurations.counterRollUp.duration,
      curve: AppDurations.counterRollUp.curve,
      builder: (BuildContext context, int current, Widget? child) {
        // Tabular figures come from the style token, so the layout does not
        // twitch on every frame of the count-up.
        return Text('$current', style: style);
      },
    );
  }
}
