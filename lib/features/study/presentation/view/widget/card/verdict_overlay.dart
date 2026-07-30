import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_gesture.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

/// Colour creeping in from the edge the card is being pulled towards.
///
/// Reports the **direction of the judgement**, not whether it is right:
/// correctness is unknown until the finger lets go. That is why green here means
/// "you are saying the translation is correct", not "correct answer".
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

    final Color color = side == Verdict.translationCorrect
        ? context.colors.verdictTrue
        : context.colors.verdictFalse;
    final bool fromRight = side == Verdict.translationCorrect;

    return IgnorePointer(
      child: ClipRRect(
        borderRadius: const BorderRadius.all(
          Radius.circular(AppRadii.radiusCard),
        ),
        child: FractionallySizedBox(
          alignment: fromRight ? Alignment.centerRight : Alignment.centerLeft,
          widthFactor: AppGesture.overlayWidthFactor,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: fromRight ? Alignment.centerRight : Alignment.centerLeft,
                end: fromRight ? Alignment.centerLeft : Alignment.centerRight,
                colors: <Color>[
                  color.withValues(alpha: AppGesture.overlayMaxAlpha * tension),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
