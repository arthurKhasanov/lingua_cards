import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';
import 'package:lingua_cards/features/home/presentation/view/model/home_stats_view_model.dart';

/// Answers given, accuracy, and how far through the dictionary the user is.
///
/// The three numbers the brief asks for that are not a streak — right, wrong and
/// the percentage — plus the progress visualisation it leaves to us
/// (`product_spec.md` §5.1). One glass panel rather than three more chips: the
/// chips above are single numbers, and these belong together as one sentence about
/// how the answering is going.
///
/// The bar shows **the ratio of right to wrong**, one green run against one red
/// one *(revision 2026-07-30, evening — replaces «learned out of fifty»)*. The
/// previous version could not move until some word collected its third correct
/// answer, so two whole rounds of correct answering left it flat at zero: a bar
/// that stands still while the user does everything right reads as broken. The
/// ratio moves on the first answer and is the same number as the percent printed
/// above it.
class HomeAccuracyBar extends StatelessWidget {
  const HomeAccuracyBar({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StatisticsBloc, StatisticsState, HomeStatsViewModel>(
      selector: (StatisticsState state) => HomeStatsViewModel.of(state.stats),
      builder: (BuildContext context, HomeStatsViewModel model) {
        return ClipRRect(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusChip),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: AppShadows.glassBlurSigma,
              sigmaY: AppShadows.glassBlurSigma,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.surfaceGlass,
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadii.radiusChip),
                ),
                boxShadow: context.shadows.shadowChip,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _AnswerCounts(model: model),
                    const SizedBox(height: AppSpacing.sm),
                    // No caption under the bar (removed 2026-07-30): the two
                    // counts and the percent above already name what it draws.
                    _VerdictRatioBar(
                      fraction: model.accuracyFraction,
                      hasAnswers: model.hasAnswers,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// «Верно 42 · Ошибок 8 · 84% точность».
///
/// The counts carry the verdict colours, the same two the pips and the overlay
/// use: right is `verdictTrue`, wrong is `verdictFalse`. On a glass backing, so
/// the colour clears AA (`design_tokens.md`, rule 3).
class _AnswerCounts extends StatelessWidget {
  const _AnswerCounts({required this.model});

  final HomeStatsViewModel model;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        _Count(
          label: context.l10n.homeAnswersCorrect,
          value: model.correct,
          color: context.colors.verdictTrue,
        ),
        _Count(
          label: context.l10n.homeAnswersWrong,
          value: model.wrong,
          color: context.colors.verdictFalse,
        ),
        Text(
          context.l10n.homeAccuracy(model.accuracyPercent),
          style: AppTypography.tabular(
            AppTypography.label,
          ).copyWith(color: context.colors.textPrimary),
        ),
      ],
    );
  }
}

/// One labelled count.
class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: AppTypography.label.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '$value',
          style: AppTypography.tabular(
            AppTypography.label,
          ).copyWith(color: color),
        ),
      ],
    );
  }
}

/// Right against wrong, as one bar: the green run is the correct share, the red
/// remainder is the wrong one.
///
/// Two runs rather than a fill over a neutral track, because the statement is a
/// comparison of two quantities, not progress towards an end. The colours are the
/// verdict pair the counts above already use, so the bar needs no legend.
///
/// Fills over `ringFill` — the same motion the round result's ring uses, because
/// it is the same statement: a share of a whole, arriving rather than being there.
class _VerdictRatioBar extends StatelessWidget {
  const _VerdictRatioBar({required this.fraction, required this.hasAnswers});

  final double fraction;

  /// Before the first answer there is no ratio. The bar stays on the neutral
  /// track: painting it fully red would report a hundred percent of mistakes to
  /// someone who has not answered at all.
  final bool hasAnswers;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(AppSpacing.xs)),
      child: SizedBox(
        height: AppSpacing.sm,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ColoredBox(
                color: hasAnswers
                    ? context.colors.verdictFalse
                    : context.colors.border,
              ),
            ),
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: fraction.clamp(0.0, 1.0)),
                duration: context.reduceMotion
                    ? Duration.zero
                    : AppDurations.ringFill.duration,
                curve: AppDurations.ringFill.curve,
                builder: (BuildContext context, double value, Widget? _) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    // `heightFactor: 1` is load-bearing. `Align` hands down loose
                    // constraints, and a `ColoredBox` with no child collapses to
                    // zero height under them — the fill was being painted, one
                    // pixel tall, which is why the bar looked stuck at empty.
                    child: FractionallySizedBox(
                      widthFactor: value,
                      heightFactor: 1,
                      child: ColoredBox(color: context.colors.verdictTrue),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
