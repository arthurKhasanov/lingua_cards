import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/study/presentation/view/model/study_card_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/word_progress_checks.dart';

/// The card itself: word, divider, proposed translation, three ticks.
///
/// Takes a view model through the constructor rather than reading the bloc: the
/// swiper hands each card its own data by index, so this is not state flowing down
/// a tree but an argument to a builder.
///
/// The hierarchy "word matters more than translation" is carried by size and
/// colour: the word is what the user knows, the translation is what they judge.
class StudyCardWidget extends StatelessWidget {
  const StudyCardWidget({required this.model, super.key});

  final StudyCardViewModel model;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppRadii.radiusCard),
        ),
        boxShadow: context.shadows.shadowCard,
        border: Border.all(
          color: context.shadows.clayHighlight,
          // ignore: avoid_redundant_argument_values
          width: AppShadows.clayHighlightWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          children: <Widget>[
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Shrinks rather than clips: the word is always readable in
                    // full (`design_tokens.md` §2).
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        model.word,
                        maxLines: 1,
                        style: AppTypography.wordPrimary.copyWith(
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    // Separates the fact from the proposal.
                    FractionallySizedBox(
                      widthFactor: 0.4,
                      child: Container(
                        height: AppShadows.clayHighlightWidth,
                        color: context.colors.border,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        model.proposedTranslation,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: AppTypography.translation.copyWith(
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            WordProgressChecks(
              filled: model.filledTicks,
              total: StudyCardViewModel.totalTicks,
            ),
          ],
        ),
      ),
    );
  }
}
