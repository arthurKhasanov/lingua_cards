import 'dart:ui' show lerpDouble;

import 'package:flutter/cupertino.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_gesture.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

/// 👍 / 👎 — what the swipe *claims* about the translation.
///
/// Revision 2026-07-30: invisible while the card rests, slides in from the edge
/// **on the side being pulled**, on top of the card. The side matches the
/// direction of the gesture and that is the whole point — a sign appearing
/// opposite the finger would confuse, and confused swipe semantics break the
/// understanding of the entire mechanic.
///
/// On top of the card rather than beside it because the card is as wide as the
/// screen minus its inset: on the side being pulled there is no free space at all.
///
/// A vector glyph, never an emoji: an emoji ignores the token colour, and this
/// sign has to fill with `verdictTrue`/`verdictFalse` in step with the overlay.
class VerdictSign extends StatelessWidget {
  const VerdictSign({required this.tension, required this.verdict, super.key});

  /// The single `t`, shared with the tilt and the overlay.
  final double tension;

  /// Which side is being pulled; `null` while the card rests.
  final Verdict? verdict;

  @override
  Widget build(BuildContext context) {
    final Verdict? side = verdict;
    // Nothing at rest: the sign answers a gesture, it does not wait for one.
    if (side == null || tension <= 0) {
      return const SizedBox.shrink();
    }

    final bool isCorrectSide = side == Verdict.translationCorrect;
    final double size = lerpDouble(
      AppGesture.verdictSignSize,
      AppGesture.verdictSignSizeMax,
      tension,
    )!;
    final Color color = Color.lerp(
      context.colors.textSecondary,
      isCorrectSide ? context.colors.verdictTrue : context.colors.verdictFalse,
      tension,
    )!;

    return IgnorePointer(
      child: Align(
        alignment: isCorrectSide ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.only(
            // Slides out from behind the edge: fully hidden at rest, fully inside
            // at the threshold.
            left: isCorrectSide ? 0 : AppGesture.verdictSignInset * tension,
            right: isCorrectSide ? AppGesture.verdictSignInset * tension : 0,
          ),
          child: Opacity(
            opacity: tension.clamp(0, 1),
            child: Icon(
              isCorrectSide
                  ? CupertinoIcons.hand_thumbsup_fill
                  : CupertinoIcons.hand_thumbsdown_fill,
              size: size,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
