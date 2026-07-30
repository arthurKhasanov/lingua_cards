import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/swipe_card_stack.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/answer_alert.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/learned_confetti.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/listener/study_feedback_listener.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/progress_dots/round_progress_dots.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/states/round_result_panel.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/streak/streak_chip.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';

/// Composition plus the one-shot feedback listener.
///
/// Two levels in the header rather than one row: a streak chip and ten pips side
/// by side come to 244 pt against the 280 pt a narrow iPhone has (`screens.md` §2).
class StudyContent extends StatefulWidget {
  const StudyContent({super.key});

  @override
  State<StudyContent> createState() => _StudyContentState();
}

class _StudyContentState extends State<StudyContent> {
  final GlobalKey<AnswerAlertHostState> _alertHost =
      GlobalKey<AnswerAlertHostState>();
  final GlobalKey<LearnedConfettiState> _confetti =
      GlobalKey<LearnedConfettiState>();

  @override
  Widget build(BuildContext context) {
    return StudyFeedbackListener(
      alertHost: _alertHost,
      confetti: _confetti,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPaddingH,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: StreakChip(),
                ),
                const SizedBox(height: AppSpacing.md),
                const Align(child: RoundProgressDots()),
                Expanded(
                  child: AnswerAlertHost(
                    key: _alertHost,
                    child: Stack(
                      children: <Widget>[
                        const Center(child: _StudyBody()),
                        LearnedConfetti(key: _confetti),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The card, the result, or the message that there is nothing to learn.
class _StudyBody extends StatelessWidget {
  const _StudyBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StudyBloc, StudyState>(
      builder: (BuildContext context, StudyState state) {
        return AnimatedSwitcher(
          duration: AppDurations.normal.duration,
          switchInCurve: AppDurations.normal.curve,
          child: switch (state) {
            // No spinner: the round comes from a local box (`product_spec.md` §6.4).
            StudyLoading() => const SizedBox.shrink(),
            StudyInProgress() => SwipeCardStack(
              key: ValueKey<int>(
                state.round.cards.length + state.round.position,
              ),
              cards: state.round.cards.sublist(state.round.position),
              progressByWordId: state.progressByWordId,
              onVerdict: (verdict) =>
                  context.read<StudyBloc>().add(StudyAnswerSubmitted(verdict)),
            ),
            StudyRoundResult() => RoundResultPanel(
              onDone: () => context.router.maybePop(),
            ),
            StudyFailure() => _StudyFailureMessage(failure: state.failure),
          },
        );
      },
    );
  }
}

/// Every word learned, or the dictionary could not be read.
///
/// The user is never shown a storage error, so both cases say the same friendly
/// thing — the difference matters to the log, not to them.
class _StudyFailureMessage extends StatelessWidget {
  const _StudyFailureMessage({required this.failure});

  final Object failure;

  @override
  Widget build(BuildContext context) {
    final bool isEverythingLearned = failure is NothingLeftToLearnFailure;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          isEverythingLearned
              ? context.l10n.homeAllLearnedTitle
              : context.l10n.homeAllLearnedBody,
          textAlign: TextAlign.center,
          style: AppTypography.titleLarge.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextButton(
          onPressed: () => context.router.maybePop(),
          child: Text(context.l10n.roundResultDone),
        ),
      ],
    );
  }
}
