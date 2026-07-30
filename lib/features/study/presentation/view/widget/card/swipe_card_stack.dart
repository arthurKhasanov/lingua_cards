import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_gesture.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/features/study/presentation/view/model/study_card_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/model/verdict_drag.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

/// The card stack and the gesture. **The only file that knows about
/// `flutter_card_swiper`** — replacing the swiper must not touch the bloc
/// (rule 14).
///
/// What the package gives us: the drag, the tilt, the fly-out, and the offset
/// percentage that the overlay, the sign and the haptic all read.
///
/// What it does not give, and what is therefore missing from the app (recorded as
/// deviations from the brief in `product_spec.md` §6.5 and §11): a velocity
/// threshold — the package confirms an answer by distance alone — and a spring
/// snap back, because it animates a `Tween` and does not expose the physics.
///
/// The tension goes out through [drag] rather than into `setState` (revision
/// 2026-07-30): the overlay it feeds now covers the whole screen and hangs above
/// this widget, and writing a notifier keeps the per-frame rebuild to the two
/// widgets that need it instead of the card stack.
class SwipeCardStack extends StatefulWidget {
  const SwipeCardStack({
    required this.cards,
    required this.progressByWordId,
    required this.drag,
    required this.onVerdict,
    super.key,
  });

  final List<StudyCard> cards;
  final Map<String, int> progressByWordId;

  /// Written every frame of the drag, reset when the card leaves or comes back.
  final ValueNotifier<VerdictDrag> drag;

  /// Fired once per confirmed answer. A snap back reports nothing (rule 4).
  final ValueChanged<Verdict> onVerdict;

  @override
  State<SwipeCardStack> createState() => _SwipeCardStackState();
}

class _SwipeCardStackState extends State<SwipeCardStack> {
  /// True while the card is past the threshold. Reset on the way back, so
  /// crossing again fires the haptic again — once per crossing (rule 2).
  bool _isPastThreshold = false;

  void _onOffsetChanged(int horizontalPercentage) {
    // The package reports the drag as a percentage of its own `threshold`, which
    // is `swipeDistanceThresholdPt`. So 100 here *is* the answer threshold, and
    // dividing by it gives the same `t` the tilt and the sign run on.
    final double tension = (horizontalPercentage.abs() / 100).clamp(0.0, 1.0);
    final Verdict? side = horizontalPercentage == 0
        ? null
        : horizontalPercentage > 0
        ? Verdict.translationCorrect
        : Verdict.translationFalse;

    if (tension >= 1 && !_isPastThreshold) {
      _isPastThreshold = true;
      // Haptic at the crossing, not on the answer: the answer is a good half
      // second away, and by then the two would blur into one.
      HapticFeedback.mediumImpact();
    } else if (tension < 1 && _isPastThreshold) {
      _isPastThreshold = false;
    }

    widget.drag.value = VerdictDrag(tension: tension, side: side);
  }

  bool _onSwipe(int previousIndex, int? currentIndex, CardSwiperDirection dir) {
    _isPastThreshold = false;
    widget.drag.value = const VerdictDrag.resting();

    // `CardSwiperDirection` is an angle wrapped in a class, not an enum, so this
    // is a comparison rather than a switch — and `isCloseTo` is the package's own
    // way of saying "near enough to the right", tolerance included.
    if (dir.isCloseTo(CardSwiperDirection.right)) {
      widget.onVerdict(Verdict.translationCorrect);
      return true;
    }
    if (dir.isCloseTo(CardSwiperDirection.left)) {
      widget.onVerdict(Verdict.translationFalse);
      return true;
    }
    // Vertical is ignored: the judgement is horizontal only (§6.5).
    return false;
  }

  @override
  void dispose() {
    // The notifier outlives this widget — it belongs to the screen — so the layer
    // above must not be left holding a tension from a card that is gone.
    widget.drag.value = const VerdictDrag.resting();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CardSwiper(
      cardsCount: widget.cards.length,
      // Two cards, so the round looks like the deck the user tapped (revision
      // 2026-07-30, replaces the single card of the same day). The one behind is
      // deliberately blank — see `cardBuilder` — so the stack reads as a stack
      // without spoiling the next word.
      numberOfCardsDisplayed: min(2, widget.cards.length),
      isLoop: false,
      padding: EdgeInsets.zero,
      // Points of travel, not a percentage: the package compares this against the
      // drag itself and asserts 1..100 (`AppGesture.swipeDistanceThresholdPt`).
      threshold: AppGesture.swipeDistanceThresholdPt.round(),
      maxAngle: AppGesture.cardMaxTiltDeg,
      // The card behind peeks out *above* the face card, and by the same step the
      // home deck uses — this is the same object, seen on the next screen.
      scale: AppSpacing.deckBackCardScale,
      duration: AppDurations.cardFlyOut.duration,
      allowedSwipeDirection: const AllowedSwipeDirection.only(
        left: true,
        right: true,
      ),
      backCardOffset: const Offset(0, -AppSpacing.sm),
      onSwipe: _onSwipe,
      cardBuilder:
          (
            BuildContext context,
            int index,
            int horizontalOffsetPercentage,
            int verticalOffsetPercentage,
          ) {
            if (index == 0) {
              // Reading the offset during a build and then writing the notifier
              // is not allowed either, so the update is deferred by one frame.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _onOffsetChanged(horizontalOffsetPercentage);
                }
              });
            }

            // Every card carries its word, the ones behind included (founder's
            // call, 2026-07-30). The first version drew them blank so the next
            // word would not be given away — but only a sliver of the card behind
            // is visible, the word on it is never legible, and a blank card in a
            // stack of written ones reads as a rendering fault.
            final StudyCard card = widget.cards[index];
            return StudyCardWidget(
              model: StudyCardViewModel.of(card, widget.progressByWordId),
            );
          },
    );
  }
}
