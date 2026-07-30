import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';

/// One pip of the round: a circle with no glyph.
///
/// Unlike a word tick it can be red — the pip is tied to one card of this round,
/// and the round is where a mistake is a fact worth showing.
class RoundProgressDot extends StatelessWidget {
  const RoundProgressDot({required this.answer, super.key});

  /// `null` — not answered yet, `true` — correct, `false` — wrong.
  final bool? answer;

  @override
  Widget build(BuildContext context) {
    final bool? isCorrect = answer;

    return AnimatedContainer(
      duration: AppDurations.pipFill.duration,
      curve: AppDurations.pipFill.curve,
      width: AppSpacing.pipSize,
      height: AppSpacing.pipSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (isCorrect) {
          null => null,
          true => context.colors.verdictTrue,
          false => context.colors.verdictFalse,
        },
        border: isCorrect == null
            ? Border.all(
                color: context.colors.indicatorBorder,
                // ignore: avoid_redundant_argument_values
                width: AppSpacing.pipBorderWidth,
              )
            : null,
      ),
    );
  }
}
