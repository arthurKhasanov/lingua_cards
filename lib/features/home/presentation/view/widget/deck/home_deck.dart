import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/deck/deck_card_layer.dart';

/// The deck: three cards, and the way into a round.
///
/// **Tap = lift = transition**, one movement rather than "animate, then navigate"
/// (`product_spec.md` §5.2). The lift itself is the route transition declared in
/// `AppRouter`; this widget only starts it.
///
/// Three layers exactly: fewer does not read as a stack, more eats vertical space
/// on an SE for nothing (`screens.md` §1.2).
///
/// [onOpen] rather than pushing a route from here: navigation belongs to the
/// composition, and a callback is what makes "a second tap does nothing" testable
/// without standing up a router.
class HomeDeck extends StatefulWidget {
  const HomeDeck({required this.onOpen, super.key});

  /// Shared by the top card and the study card, so the lift reads as "this card
  /// became that card".
  static const String heroTag = 'study-card';

  final Future<void> Function() onOpen;

  @override
  State<HomeDeck> createState() => _HomeDeckState();
}

class _HomeDeckState extends State<HomeDeck> {
  bool _isPressed = false;
  bool _isOpening = false;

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
          // Room for the layers peeking out below the top card, plus the
          // between-sections gap: without it the deck fills the screen edge to
          // edge and the bottom of the stack is clipped by the Expanded above.
          padding: const EdgeInsets.only(
            top: AppSpacing.lg,
            bottom: AppSpacing.xxl,
          ),
          child: AspectRatio(
            aspectRatio: AppSpacing.cardAspectRatio,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                const DeckCardLayer(
                  offsetY: AppSpacing.md + AppSpacing.xs,
                  scale: 0.92,
                  opacity: 0.45,
                  isTop: false,
                ),
                const DeckCardLayer(
                  offsetY: AppSpacing.sm,
                  scale: 0.96,
                  opacity: 0.7,
                  isTop: false,
                ),
                Hero(
                  tag: HomeDeck.heroTag,
                  child: DeckCardLayer(
                    offsetY: 0,
                    scale: 1,
                    opacity: 1,
                    isTop: true,
                    child: Text(
                      context.l10n.homeStartButton,
                      textAlign: TextAlign.center,
                      style: AppTypography.button.copyWith(
                        color: context.colors.primary,
                      ),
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
