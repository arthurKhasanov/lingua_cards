import 'package:flutter/cupertino.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';

/// Three ticks: how far this word has got towards being learned.
///
/// Still unlike the round pips above on two counts (`design_tokens.md` §8): a
/// rounded square instead of a circle, and a checkmark instead of nothing.
///
/// **Green as of the 2026-07-30 revision.** Orange was there to stop a tick
/// reading as "the answer was right" while the verdict overlay tinted the card
/// itself green; the overlay has since moved off the card to the screen edges, so
/// nothing green remains on the card to confuse it with, and green is what
/// "progress towards done" looks like.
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

/// One tick, and the small celebration when it fills.
///
/// The pop is the only movement on the card after an answer, and it is deliberate:
/// the ticks are the one thing on screen that says "this word is nearly done", and
/// a colour swap alone goes unnoticed at 18 pt.
class _Tick extends StatefulWidget {
  const _Tick({required this.isFilled});

  final bool isFilled;

  @override
  State<_Tick> createState() => _TickState();
}

class _TickState extends State<_Tick> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: AppDurations.streakBump.duration,
  );

  late final Animation<double> _scale = Tween<double>(
    begin: 1,
    end: 1.25,
  ).chain(CurveTween(curve: AppDurations.streakBump.curve)).animate(_pop);

  @override
  void didUpdateWidget(_Tick oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Filling is celebrated; nothing ever un-fills, so there is no other case.
    if (widget.isFilled && !oldWidget.isFilled && !context.reduceMotion) {
      _pop.forward(from: 0).then((_) {
        if (mounted) {
          _pop.reverse();
        }
      });
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isFilled = widget.isFilled;

    return ScaleTransition(
      scale: _scale,
      child: AnimatedContainer(
        duration: AppDurations.fast.duration,
        curve: AppDurations.fast.curve,
        width: AppSpacing.tickSize,
        height: AppSpacing.tickSize,
        decoration: BoxDecoration(
          color: isFilled ? context.colors.verdictTrue : null,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusTick),
          ),
          // The chip shadow, short and dense: it lifts a filled tick off the card
          // without the 32 pt smudge the card's own shadow would put under an
          // 18 pt square.
          boxShadow: isFilled ? context.shadows.shadowChip : null,
          border: isFilled
              ? null
              : Border.all(
                  color: context.colors.indicatorBorder,
                  width: AppSpacing.tickBorderWidth,
                ),
        ),
        child: isFilled
            ? Icon(
                // `checkmark_alt` rather than `checkmark`: the heavier stroke is
                // the difference between a readable mark and a grey smear at
                // 12 pt.
                CupertinoIcons.checkmark_alt,
                size: AppSpacing.tickGlyphSize,
                // The colour of the card, so the mark reads as cut out of the
                // surface rather than painted on top of the green.
                color: context.colors.surface,
              )
            : null,
      ),
    );
  }
}
