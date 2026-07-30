import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:lingua_cards/core/router/hero_tags.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_gesture.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/features/study/presentation/view/model/study_card_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_overlay.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_sign.dart';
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
class SwipeCardStack extends StatefulWidget {
  const SwipeCardStack({
    required this.cards,
    required this.progressByWordId,
    required this.onVerdict,
    super.key,
  });

  final List<StudyCard> cards;
  final Map<String, int> progressByWordId;

  /// Fired once per confirmed answer. A snap back reports nothing (rule 4).
  final ValueChanged<Verdict> onVerdict;

  @override
  State<SwipeCardStack> createState() => _SwipeCardStackState();
}

class _SwipeCardStackState extends State<SwipeCardStack> {
  /// Tension of the current drag, 0..1 — the single `t` behind the tilt, the
  /// overlay and the sign, so all three peak exactly at the threshold.
  double _tension = 0;
  Verdict? _side;

  /// True while the card is past the threshold. Reset on the way back, so
  /// crossing again fires the haptic again — once per crossing (rule 2).
  bool _isPastThreshold = false;

  void _onOffsetChanged(int horizontalPercentage) {
    // The package reports the offset as a percentage of card width; our threshold
    // is a fraction of screen width, and `threshold` below is set from it, so the
    // percentage is already relative to the same distance.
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

    if (tension != _tension || side != _side) {
      setState(() {
        _tension = tension;
        _side = side;
      });
    }
  }

  bool _onSwipe(int previousIndex, int? currentIndex, CardSwiperDirection dir) {
    _isPastThreshold = false;
    setState(() {
      _tension = 0;
      _side = null;
    });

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
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        CardSwiper(
          cardsCount: widget.cards.length,
          // One card on screen. Two made the deck's own layers visible around the
          // edges of the active card, and `screens.md` §2.3 describes a single
          // card here — the stack belongs to home.
          numberOfCardsDisplayed: 1,
          isLoop: false,
          padding: EdgeInsets.zero,
          // Percentage of card width that confirms an answer.
          threshold: (AppGesture.swipeDistanceThreshold * 100).round(),
          maxAngle: AppGesture.cardMaxTiltDeg,
          // The package tilts and scales the card behind the top one by default;
          // here the stack is a single visible card, so both are neutralised.
          duration: AppDurations.cardFlyOut.duration,
          allowedSwipeDirection: const AllowedSwipeDirection.only(
            left: true,
            right: true,
          ),
          backCardOffset: Offset.zero,
          onSwipe: _onSwipe,
          cardBuilder:
              (
                BuildContext context,
                int index,
                int horizontalOffsetPercentage,
                int verticalOffsetPercentage,
              ) {
                if (index == 0) {
                  // Reading the offset during a build and then calling setState is
                  // not allowed, so the update is deferred by one frame.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _onOffsetChanged(horizontalOffsetPercentage);
                    }
                  });
                }

                final StudyCard card = widget.cards[index];
                final Widget cardWidget = StudyCardWidget(
                  model: StudyCardViewModel.of(card, widget.progressByWordId),
                );

                return AspectRatio(
                  aspectRatio: AppSpacing.cardAspectRatio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      // Only the top card takes the tag: two Heroes sharing one tag
                      // on the same screen is an error, and the deck continues into
                      // the card the user is about to answer.
                      if (index == 0)
                        Hero(tag: HeroTags.studyCard, child: cardWidget)
                      else
                        cardWidget,
                      if (index == 0) ...<Widget>[
                        VerdictOverlay(tension: _tension, verdict: _side),
                        VerdictSign(tension: _tension, verdict: _side),
                      ],
                    ],
                  ),
                );
              },
        ),
      ],
    );
  }
}
