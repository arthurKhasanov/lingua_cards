import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';

/// «50 слов ждут. Свайп решает всё» — between the numbers and the deck, and only
/// while all three numbers are zero.
///
/// The zeros themselves stay on screen: they honestly say there is no progress yet
/// (rule 3). This line explains what to do about it.
class HomeFirstRunHint extends StatelessWidget {
  const HomeFirstRunHint({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StatisticsBloc, StatisticsState, bool>(
      selector: (StatisticsState state) => state.stats.isEmpty,
      builder: (BuildContext context, bool isFirstRun) {
        if (!isFirstRun) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: Text(
            context.l10n.homeFirstRunHint,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        );
      },
    );
  }
}
