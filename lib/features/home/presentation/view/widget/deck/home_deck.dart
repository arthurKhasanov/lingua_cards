import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/router/hero_flight.dart';
import 'package:lingua_cards/core/router/hero_tags.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/core/widget/app_emoji.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/deck/deck_card_layer.dart';

/// The deck: three cards, and the way into a round.
///
/// **Tap = lift = transition**, one movement rather than "animate, then navigate"
/// (`product_spec.md` §5.2). The lift itself is the route transition declared in
/// `AppRouter`; this widget only starts it.
///
/// Three layers exactly: fewer does not read as a stack, more eats vertical space
/// on an SE for nothing (`screens.md` §1.2). The two behind the top card peek out
/// **above** it and nudge upwards on a long cycle — an invitation to tap.
///
/// [onOpen] rather than pushing a route from here: navigation belongs to the
/// composition, and a callback is what makes "a second tap does nothing" testable
/// without standing up a router.
class HomeDeck extends StatefulWidget {
  const HomeDeck({required this.onOpen, super.key});

  final Future<void> Function() onOpen;

  @override
  State<HomeDeck> createState() => _HomeDeckState();
}

class _HomeDeckState extends State<HomeDeck> with SingleTickerProviderStateMixin {
  /// Resting offsets: negative, because the stack peeks out above the top card.
  static const double _secondLayerOffset = -AppSpacing.sm;
  static const double _thirdLayerOffset = -(AppSpacing.md + AppSpacing.xs);

  /// How high the cards behind jump. From the spacing scale, not a number of its
  /// own — one step up the scale is exactly the "twice as high" that was asked for.
  static const double _nudgeHeight = AppSpacing.sm;

  late final AnimationController _nudge = AnimationController(vsync: this, duration: AppDurations.deckNudgeCycle);

  /// One rise-and-fall inside the cycle, then stillness until it repeats.
  ///
  /// The third card leads and the second follows: a phase shift is what makes two
  /// cards read as a stack shuffling rather than one block twitching.
  late final Animation<double> _secondRise = _riseAnimation(begin: 0.06);
  late final Animation<double> _thirdRise = _riseAnimation(begin: 0.0);

  bool _isPressed = false;
  bool _isOpening = false;

  Animation<double> _riseAnimation({required double begin}) {
    final int riseMs = AppDurations.deckNudgeRise.duration.inMilliseconds;
    final int settleMs = AppDurations.deckNudgeSettle.duration.inMilliseconds;
    final double jumpFraction = (riseMs + settleMs) / AppDurations.deckNudgeCycle.inMilliseconds;

    // Up, then down with a bounce. Each phase carries its own curve and its own
    // share of the sequence, weighted by its duration — the weights are the
    // durations, so changing a token changes the timing and nothing else.
    return TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0, end: 1).chain(CurveTween(curve: AppDurations.deckNudgeRise.curve)),
        weight: riseMs.toDouble(),
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1, end: 0).chain(CurveTween(curve: AppDurations.deckNudgeSettle.curve)),
        weight: settleMs.toDouble(),
      ),
    ]).animate(
      CurvedAnimation(
        parent: _nudge,
        // Linear here: the shaping lives in the two phases above, and layering a
        // third curve on top of them would make the bounce unpredictable.
        curve: Interval(begin, begin + jumpFraction),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion: the stack simply stands still. This is decoration, and
    // decoration is what the setting switches off (`design_tokens.md` §6).
    if (context.reduceMotion) {
      _nudge.stop();
      _nudge.value = 0;
    } else if (!_nudge.isAnimating) {
      _nudge.repeat();
    }
  }

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    // A second tap while the transition runs would push two study screens.
    if (_isOpening) {
      return;
    }
    setState(() => _isOpening = true);

    await widget.onOpen();

    if (mounted) {
      setState(() => _isOpening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _open,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        // Press changes scale only — layout bounds do not move (§6).
        scale: _isPressed ? AppDurations.pressScale : 1,
        duration: AppDurations.pressFeedback.duration,
        curve: AppDurations.pressFeedback.curve,
        child: Padding(
          // Room above for the layers that peek out, plus the between-sections gap
          // below; without it the deck fills the screen edge to edge and the top of
          // the stack is clipped by the Expanded around it.
          padding: const EdgeInsets.only(top: AppSpacing.xxl, bottom: AppSpacing.lg),
          child: AspectRatio(
            aspectRatio: AppSpacing.cardAspectRatio,
            child: AnimatedBuilder(
              animation: _nudge,
              builder: (BuildContext context, Widget? child) {
                return Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    DeckCardLayer(
                      offsetY: _thirdLayerOffset - _thirdRise.value * _nudgeHeight,
                      scale: 0.92,
                      isTop: false,
                    ),
                    DeckCardLayer(
                      offsetY: _secondLayerOffset - _secondRise.value * _nudgeHeight,
                      scale: 0.96,
                      isTop: false,
                    ),
                    // The top card never moves: the caption on it must not shake.
                    child!,
                  ],
                );
              },
              child: Hero(
                tag: HeroTags.studyCard,
                // One card becoming the other, rather than the round's card
                // standing in for the deck's from the first frame.
                flightShuttleBuilder: crossfadeHeroFlight,
                child: DeckCardLayer(
                  offsetY: 0,
                  scale: 1,
                  isTop: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // The flame over the caption, at `displayNumber` size: the
                      // face of the deck is what the whole home screen points at,
                      // and a card with only 17 pt of text on it reads as empty.
                      Text(AppEmoji.flame, style: AppTypography.displayNumber.copyWith(fontSize: 152)),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        context.l10n.homeStartButton,
                        textAlign: TextAlign.center,
                        style: AppTypography.button.copyWith(color: context.colors.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
