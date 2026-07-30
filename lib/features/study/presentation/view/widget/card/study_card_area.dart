import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/router/hero_flight.dart';
import 'package:lingua_cards/core/router/hero_tags.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/model/study_card_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/model/verdict_drag.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card_surface.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/swipe_card_stack.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/states/round_result_panel.dart';
/// The card-shaped part of the screen: the card, or the result in its place.
///
/// The card's rectangle is fixed here rather than inside the swiper, because it is
/// what the `Hero` from the home deck flies into: a hero whose bounds were the
/// whole free area would stretch the deck's card into a banner halfway through the
/// flight.
///
/// **Exactly one `Hero` with this tag is alive at any moment.** That is why the
/// phases below are switched outright instead of crossfaded — a crossfade would
/// put two heroes carrying one tag on screen together, and the flight from home
/// arrives while the round is still being read from the box.
class StudyCardArea extends StatelessWidget {
  const StudyCardArea({required this.drag, required this.onDone, super.key});

  /// Written by the gesture, read by the screen-wide verdict layer.
  final ValueNotifier<VerdictDrag> drag;

  /// «Готово» in the result: back to home.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: AppSpacing.cardAspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            _CardPhase(drag: drag),
            _ResultPhase(onDone: onDone),
          ],
        ),
      ),
    );
  }
}

/// The hero carrier: the swiper while there are cards left, a bare surface while
/// the round is being built and once it is over.
class _CardPhase extends StatelessWidget {
  const _CardPhase({required this.drag});

  final ValueNotifier<VerdictDrag> drag;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StudyBloc, StudyState>(
      builder: (BuildContext context, StudyState state) {
        final bool hasCardsLeft =
            state is StudyInProgress &&
            state.round.position < state.round.cards.length;

        return Hero(
          tag: HeroTags.studyCard,
          flightShuttleBuilder: crossfadeHeroFlight,
          child: hasCardsLeft
              ? HeroFlightStandIn(
                  // The flight carries a plain card, not the swiper: see
                  // `HeroFlightStandIn`.
                  standIn: StudyCardWidget(
                    model: StudyCardViewModel.of(
                      state.round.cards[state.round.position],
                      state.progressByWordId,
                    ),
                  ),
                  child: SwipeCardStack(
                    // A new stack per answer: the swiper owns its index, and
                    // the round's position is the truth.
                    key: ValueKey<int>(
                      state.round.cards.length + state.round.position,
                    ),
                    cards: state.round.cards.sublist(state.round.position),
                    progressByWordId: state.progressByWordId,
                    drag: drag,
                    onVerdict: (verdict) => context.read<StudyBloc>().add(
                      StudyAnswerSubmitted(verdict),
                    ),
                  ),
                )
              : const StudyCardSurface(),
        );
      },
    );
  }
}

/// The result, fading in over the card's own rectangle (rule 11).
class _ResultPhase extends StatelessWidget {
  const _ResultPhase({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StudyBloc, StudyState, bool>(
      selector: (StudyState state) => state is StudyRoundResult,
      builder: (BuildContext context, bool isResult) {
        return AnimatedSwitcher(
          duration: AppDurations.normal.duration,
          switchInCurve: AppDurations.normal.curve,
          child: isResult
              ? RoundResultPanel(onDone: onDone)
              : const SizedBox.shrink(),
        );
      },
    );
  }
}
