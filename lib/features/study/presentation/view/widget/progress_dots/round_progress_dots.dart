import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/progress_dots/round_progress_dot.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/answer/answer.dart';

/// The pip strip: one pip per card of the round, in the order they are answered.
///
/// As many pips as there are cards — a round shortened by an exhausted unseen pool
/// gets a shorter strip, not empty placeholders (`screens.md` §2.2). On a glass
/// backing because a coloured pip straight on the gradient would not hold its
/// contrast (`design_tokens.md`, rule 3).
class RoundProgressDots extends StatelessWidget {
  const RoundProgressDots({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StudyBloc, StudyState, List<bool?>>(
      selector: (StudyState state) {
        final List<Answer> answers = state.round.answers;
        return List<bool?>.generate(
          state.round.cards.length,
          (int i) => i < answers.length ? answers[i].isCorrect : null,
        );
      },
      builder: (BuildContext context, List<bool?> pips) {
        if (pips.isEmpty) {
          return const SizedBox.shrink();
        }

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
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (int i = 0; i < pips.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: AppSpacing.pipGap),
                      RoundProgressDot(answer: pips[i]),
                    ],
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
