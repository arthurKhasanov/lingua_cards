import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';
import 'package:lingua_cards/features/home/presentation/view/model/home_stats_view_model.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/rolling_number.dart';

/// One glass chip: a number over its caption.
///
/// Takes only configuration — which of the three it is — and reads the number
/// itself from the bloc. Passing the value in from the row would rebuild all three
/// chips whenever any one of them changed.
///
/// Colour on a glass backing rather than straight on the gradient: `primary` gives
/// 4.39:1 on the dark stop and fails AA (`design_tokens.md`, rule 3).
class HomeStatChip extends StatelessWidget {
  const HomeStatChip({required this.kind, super.key});

  final HomeStatKind kind;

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
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.md,
                  horizontal: AppSpacing.sm,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    RollingNumber(
                      value: model.valueOf(kind),
                      style: AppTypography.displayNumber.copyWith(
                        color: context.colors.textPrimary,
                      ),
                      animate: !model.isFirstRun,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _caption(context),
                      textAlign: TextAlign.center,
                      style: AppTypography.label.copyWith(
                        color: context.colors.textSecondary,
                      ),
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

  String _caption(BuildContext context) => switch (kind) {
    HomeStatKind.learned => context.l10n.homeStatsLearned,
    // «Изучаю» — first person on purpose: it reads as "what I am learning", which
    // is why the 1..2 rule behind it needs no footnote (`screens.md` §1.1).
    HomeStatKind.learning => context.l10n.homeStatsLearning,
    HomeStatKind.bestStreak => context.l10n.homeStatsBestStreak,
  };
}
