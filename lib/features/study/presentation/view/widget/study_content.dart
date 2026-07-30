import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/model/verdict_drag.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/app_bar/study_close_button.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card_area.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_layer.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/answer_alert.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/learned_confetti.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/hint/swipe_hint.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/listener/study_feedback_listener.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/progress_dots/round_progress_counter.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/progress_dots/round_progress_dots.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/streak/streak_chip.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';

/// Composition plus the one-shot feedback listener.
///
/// Two levels in the header rather than one row: the streak chip with the close
/// button beside it, and the ten pips under them — chip and pips side by side come
/// to 244 pt against the 280 pt a narrow iPhone has (`screens.md` §2).
///
/// The verdict layer is the last child of the outermost `Stack`: it answers the
/// gesture from the screen's own edges, so it sits outside both the safe area and
/// the horizontal inset that everything else obeys.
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

  /// Owned by the screen, written by the gesture, read by the verdict layer.
  final ValueNotifier<VerdictDrag> _drag = ValueNotifier<VerdictDrag>(
    const VerdictDrag.resting(),
  );

  @override
  void dispose() {
    _drag.dispose();
    super.dispose();
  }

  void _close() => context.router.maybePop();

  @override
  Widget build(BuildContext context) {
    return StudyFeedbackListener(
      alertHost: _alertHost,
      confetti: _confetti,
      child: Scaffold(
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPaddingH,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // The plate is centred on the **screen**, over the header
                      // row rather than inside it. As the row's middle child it
                      // sat centred in the gap the chip and the button left over,
                      // and that gap is not symmetric — the chip is far wider than
                      // the button, so the plate hung to the right of centre.
                      //
                      // The padding keeps it clear of the close button while it
                      // stays centred; the label inside is `Flexible`, so a plate
                      // that would not fit wraps instead of growing into the chip.
                      Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const StreakChip(),
                              const Spacer(),
                              StudyCloseButton(onClose: _close),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal:
                                  AppSpacing.minTapTarget + AppSpacing.sm,
                            ),
                            child: AnswerAlertHost(key: _alertHost),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Align(child: RoundProgressDots()),
                      const SizedBox(height: AppSpacing.xs),
                      const Align(child: RoundProgressCounter()),
                      Expanded(
                        child: Stack(
                          children: <Widget>[
                            _StudyBody(drag: _drag, onDone: _close),
                            LearnedConfetti(key: _confetti),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const SwipeHint(),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(child: VerdictLayer(drag: _drag)),
          ],
        ),
      ),
    );
  }
}

/// The card area, or the message that there is nothing to learn.
///
/// The failure message deliberately lives outside the card's rectangle: it is not
/// a card, and putting it on one would promise a swipe that does nothing.
class _StudyBody extends StatelessWidget {
  const _StudyBody({required this.drag, required this.onDone});

  final ValueNotifier<VerdictDrag> drag;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StudyBloc, StudyState, bool>(
      selector: (StudyState state) => state is StudyFailure,
      builder: (BuildContext context, bool isFailure) {
        return AnimatedSwitcher(
          duration: AppDurations.normal.duration,
          switchInCurve: AppDurations.normal.curve,
          child: isFailure
              ? _StudyFailureMessage(onDone: onDone)
              : StudyCardArea(drag: drag, onDone: onDone),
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
  const _StudyFailureMessage({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StudyBloc, StudyState, bool>(
      selector: (StudyState state) =>
          state is StudyFailure && state.failure is NothingLeftToLearnFailure,
      builder: (BuildContext context, bool isEverythingLearned) {
        return Center(
          child: Column(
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
                onPressed: onDone,
                child: Text(context.l10n.roundResultDone),
              ),
            ],
          ),
        );
      },
    );
  }
}
