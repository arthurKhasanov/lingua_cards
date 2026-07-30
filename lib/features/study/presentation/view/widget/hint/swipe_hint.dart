import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';

/// The standing hint under the card: which side means what.
///
/// It exists because the verdict signs are invisible until the gesture starts
/// (`FEATURE.md` rule 3), which leaves the very first swipe to be made blind. The
/// hint pays that back in text, and unlike a sign it does not compete with the
/// word for attention.
///
/// It states the **meaning** of the swipe, not that it advances the round: right
/// is not "next", it is the claim that the translation is true. A hint saying
/// «проведите для следующей» would teach the wrong mechanic in three words.
///
/// On the result and failure phases there is nothing to swipe, so it fades out —
/// but keeps its space. Collapsing it would grow the card rectangle by 18 pt at
/// the exact moment the result panel arrives into that rectangle.
class SwipeHint extends StatelessWidget {
  const SwipeHint({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StudyBloc, StudyState, bool>(
      selector: (StudyState state) => state is StudyInProgress,
      builder: (BuildContext context, bool isSwipeable) {
        return AnimatedOpacity(
          opacity: isSwipeable ? 1 : 0,
          duration: AppDurations.normal.duration,
          curve: AppDurations.normal.curve,
          child: ExcludeSemantics(
            excluding: !isSwipeable,
            child: Text(
              context.l10n.studySwipeHint,
              textAlign: TextAlign.center,
              style: AppTypography.footnote.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ),
        );
      },
    );
  }
}
