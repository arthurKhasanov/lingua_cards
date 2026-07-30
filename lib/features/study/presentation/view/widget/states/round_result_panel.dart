import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/model/round_result_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/states/result_ring.dart';

/// The round result, on the same screen and in the card's place.
///
/// The pips and the streak chip stay visible above it (rule 11) — the user has to
/// see which cards they got wrong, and navigating away would take that with it.
class RoundResultPanel extends StatelessWidget {
  const RoundResultPanel({required this.onDone, super.key});

  /// Back to home. Navigation belongs to the composition, not to this widget.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StudyBloc, StudyState, RoundResultViewModel>(
      selector: (StudyState state) => RoundResultViewModel.of(state.round),
      builder: (BuildContext context, RoundResultViewModel model) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.radiusCard),
            ),
            boxShadow: context.shadows.shadowCard,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              // Centred: the panel now fills the card's own rectangle (the result
              // takes the card's place, rule 11), and content pinned to the top of
              // it would leave a hole where the card used to be.
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                ResultRing(
                  fraction: model.ringFraction,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        context.l10n.roundResultScore(
                          model.correct,
                          model.total,
                        ),
                        style: AppTypography.titleLarge.copyWith(
                          color: context.colors.textPrimary,
                        ),
                      ),
                      Text(
                        context.l10n.roundResultAccuracy(model.accuracyPercent),
                        style: AppTypography.tabular(
                          AppTypography.label,
                        ).copyWith(color: context.colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                // The one primary action; «Готово» is deliberately subordinate
                // (HIG `primary-action`).
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => context.read<StudyBloc>().add(
                      const StudyRoundRestarted(),
                    ),
                    child: Text(context.l10n.roundResultRestart),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: onDone,
                    child: Text(context.l10n.roundResultDone),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
