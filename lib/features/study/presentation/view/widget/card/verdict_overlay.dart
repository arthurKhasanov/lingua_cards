import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_gesture.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

/// Colour swelling in from the screen edge the card is being pulled towards.
///
/// Reports the **direction of the judgement**, not whether it is right:
/// correctness is unknown until the finger lets go. That is why green here means
/// "you are saying the translation is correct", not "correct answer".
///
/// Revision 2026-07-30: the overlay covers the screen from its edge, on top of
/// everything, instead of tinting a strip inside the card. Inside the card it
/// competed with the word and the ticks it was painted over; from the edge it
/// reads as the screen itself answering the gesture, and the card keeps its
/// surface.
///
/// Revision 2026-07-30, second: **an arc that grows, not a strip that fades in.**
/// A full-width band at constant width could only report tension through alpha,
/// so the gesture felt like a light switch — the colour was either there or not.
/// Now the band's own geometry carries the answer: its depth is `tension` × a
/// third of the screen, and its inner edge is a curve bulging towards the middle,
/// so the shape leans further in the further the card is dragged. A third rather
/// than a half because half the screen stopped reading as a response and became a
/// wash (`design_tokens.md` §7).
class VerdictOverlay extends StatelessWidget {
  const VerdictOverlay({
    required this.tension,
    required this.verdict,
    super.key,
  });

  /// The single `t` — the same value that drives the tilt and the sign, so all
  /// three peak exactly at the threshold (`design_tokens.md` §7).
  final double tension;

  /// Which side is being pulled; `null` while the card rests.
  final Verdict? verdict;

  @override
  Widget build(BuildContext context) {
    final Verdict? side = verdict;
    if (side == null || tension <= 0) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: CustomPaint(
        painter: _VerdictArcPainter(
          tension: tension.clamp(0.0, 1.0),
          fromRight: side == Verdict.translationCorrect,
          // `overlayTrue`/`overlayFalse`, not the verdict pair: the wash is the
          // same in both schemes, and it is the only place those brighter tones
          // can live without failing contrast (`app_colors.dart`).
          color: side == Verdict.translationCorrect
              ? context.colors.overlayTrue
              : context.colors.overlayFalse,
        ),
      ),
    );
  }
}

/// The arc itself.
///
/// A painter rather than a `DecoratedBox`: the shape changes every frame of the
/// drag, and a curve that depends on a value is not something a decoration can
/// express. It repaints only when `tension` moves, which is the one thing that
/// changes while the finger is down.
class _VerdictArcPainter extends CustomPainter {
  const _VerdictArcPainter({
    required this.tension,
    required this.fromRight,
    required this.color,
  });

  final double tension;
  final bool fromRight;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double depth = size.width * AppGesture.overlayWidthFactor * tension;
    if (depth <= 0) {
      return;
    }

    // The quadratic's control point sits at twice the depth, because a quadratic
    // Bézier reaches half of its control offset at its midpoint. That is what
    // makes `depth` the actual depth of the bulge and not a number that only
    // correlates with it.
    final Path path = Path();
    if (fromRight) {
      path
        ..moveTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..quadraticBezierTo(
          size.width - depth * 2,
          size.height / 2,
          size.width,
          0,
        );
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(0, size.height)
        ..quadraticBezierTo(depth * 2, size.height / 2, 0, 0);
    }

    final double edge = fromRight ? size.width : 0;
    final double tip = fromRight ? size.width - depth : depth;

    canvas.drawPath(
      path,
      Paint()
        ..shader =
            LinearGradient(
              colors: fromRight
                  ? <Color>[
                      color.withValues(alpha: 0),
                      color.withValues(
                        alpha: AppGesture.overlayMaxAlpha * tension,
                      ),
                    ]
                  : <Color>[
                      color.withValues(
                        alpha: AppGesture.overlayMaxAlpha * tension,
                      ),
                      color.withValues(alpha: 0),
                    ],
            ).createShader(
              Rect.fromLTRB(
                fromRight ? tip : edge,
                0,
                fromRight ? edge : tip,
                size.height,
              ),
            ),
    );
  }

  @override
  bool shouldRepaint(_VerdictArcPainter oldDelegate) {
    return oldDelegate.tension != tension ||
        oldDelegate.fromRight != fromRight ||
        oldDelegate.color != color;
  }
}
