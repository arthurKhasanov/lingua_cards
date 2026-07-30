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
/// The bar shows **learned words**, not accuracy. Accuracy is a ratio and already
/// has a number; progress through the fifty is the thing a bar is good at, because
/// it has an end.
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
                    _ProgressBar(fraction: model.learnedFraction),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.l10n.homeProgress(
                        model.learned,
                        model.learnedOfTotal,
                      ),
                      textAlign: TextAlign.center,
                      style: AppTypography.tabular(
                        AppTypography.footnote,
                      ).copyWith(color: context.colors.textSecondary),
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

/// Learned words out of the dictionary, as a bar.
///
/// Fills over `ringFill` — the same motion the round result's ring uses, because
/// it is the same statement: a share of a whole, arriving rather than being there.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(AppSpacing.xs)),
      child: SizedBox(
        height: AppSpacing.sm,
        child: Stack(
          children: <Widget>[
            // The track is the empty part, and it needs a visible edge on glass.
            Positioned.fill(child: ColoredBox(color: context.colors.border)),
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
                    child: FractionallySizedBox(
                      widthFactor: value,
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
