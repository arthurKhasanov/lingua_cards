import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';

/// «6 / 10» under the pip strip.
///
/// The pips say *how it went*; this says *how far along*. Counting filled pips is
/// something the eye does badly past four, and the number is the one thing on the
/// screen that answers "how much is left" without arithmetic.
///
/// Straight on the gradient, unlike the pips: `textSecondary` clears 4.5:1 on the
/// worst stop (`design_tokens.md` §10), so it needs no glass backing — and giving
/// it one would read as a second chip.
class RoundProgressCounter extends StatelessWidget {
  const RoundProgressCounter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StudyBloc, StudyState, (int, int)>(
      selector: (StudyState state) {
        final int total = state.round.cards.length;
        // `position` is the index of the card being shown, and equals `total`
        // once the round is over — so the finished round reads «10 / 10».
        final int shown = (state.round.position + 1).clamp(0, total);
        return (shown, total);
      },
      builder: (BuildContext context, (int, int) progress) {
        final (int shown, int total) = progress;
        if (total == 0) {
          return const SizedBox.shrink();
        }

        return Text(
          context.l10n.studyRoundCounter(shown, total),
          style: AppTypography.tabular(
            AppTypography.label,
          ).copyWith(color: context.colors.textSecondary),
        );
      },
    );
  }
}
