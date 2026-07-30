import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:lingua_cards/core/theme/app_gesture.dart';
import 'package:lingua_cards/core/widget/app_emoji.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

/// 👍 / 👎 — what the swipe *claims* about the translation.
///
/// Revision 2026-07-30: invisible while the card rests, slides in from the screen
/// edge **on the side being pulled**, above everything. The side matches the
/// direction of the gesture and that is the whole point — a sign appearing
/// opposite the finger would confuse, and confused swipe semantics break the
/// understanding of the entire mechanic.
///
/// It rides the same screen-wide layer as the overlay, so the slide really does
/// start off-screen: the sign is translated fully past the edge at rest and comes
/// to `verdictSignInset` from it at the threshold.
///
/// **Emoji, not a vector glyph** *(revision 2026-07-30, founder's call)*. The
/// glyphs were chosen so the sign could fill with `verdictTrue`/`verdictFalse` as
/// the card is dragged; an emoji ignores colour, so that colouring is gone. What
/// carries the tension now is size and opacity — and the overlay behind it, which
/// still takes the verdict colour and is the larger signal of the two.
///
/// The right-hand sign is **mirrored about the vertical axis**. Both emoji are
/// drawn with the hand entering from the left, which reads correctly on the left
/// edge and backwards on the right; mirroring turns the thumb to face into the
/// screen, the way a hand reaching in from that edge would.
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
    // Fully behind the edge at rest, fully inside at the threshold. The distance
    // to travel is the sign plus its inset — anything less would leave a sliver
    // of glyph parked at the edge before the gesture starts.
    final double hidden = (size + AppGesture.verdictSignInset) * (1 - tension);

    return IgnorePointer(
      child: Align(
        alignment: isCorrectSide ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppGesture.verdictSignInset,
          ),
          child: Transform.translate(
            offset: Offset(isCorrectSide ? hidden : -hidden, 0),
            child: Opacity(
              opacity: tension.clamp(0, 1),
              child: Transform(
                alignment: Alignment.center,
                // Mirrored on the right only: see the class doc.
                transform: isCorrectSide
                    ? Matrix4.diagonal3Values(-1, 1, 1)
                    : Matrix4.identity(),
                child: Text(
                  isCorrectSide ? AppEmoji.thumbsUp : AppEmoji.thumbsDown,
                  style: TextStyle(fontSize: size),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
