import 'package:flutter/cupertino.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';

/// Three ticks: how far this word has got towards being learned.
///
/// Deliberately unlike the round pips above, on three counts at once
/// (`design_tokens.md` §8): rounded square instead of circle, a checkmark instead
/// of nothing, and `primary` instead of `verdictTrue`. Orange rather than green
/// because green would read as "the answer was right", while a tick means
/// accumulated progress.
///
/// **There is no red here.** A wrong answer leaves the ticks alone — that is the
/// difference between progress and a score.
class WordProgressChecks extends StatelessWidget {
  const WordProgressChecks({
    required this.filled,
    required this.total,
    super.key,
  });

  final int filled;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < total; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: AppSpacing.tickGap),
          _Tick(isFilled: i < filled),
        ],
      ],
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.isFilled});

  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDurations.fast.duration,
      curve: AppDurations.fast.curve,
      width: AppSpacing.tickSize,
      height: AppSpacing.tickSize,
      decoration: BoxDecoration(
        color: isFilled ? context.colors.primary : null,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppRadii.radiusTick),
        ),
        border: isFilled
            ? null
            : Border.all(
                color: context.colors.indicatorBorder,
                width: AppSpacing.tickBorderWidth,
              ),
      ),
      child: isFilled
          ? Icon(
              CupertinoIcons.checkmark,
              size: AppSpacing.tickGlyphSize,
              color: context.colors.onPrimary,
            )
          : null,
    );
  }
}
