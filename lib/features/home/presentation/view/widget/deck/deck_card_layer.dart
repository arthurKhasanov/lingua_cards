import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';

/// One card of the stack.
///
/// Everything it needs is configuration — offset, scale, opacity, whether it is the
/// top one — and none of it comes from the bloc, so the constructor is the right
/// channel (`screens.md` §1.2 holds the numbers).
class DeckCardLayer extends StatelessWidget {
  const DeckCardLayer({
    required this.offsetY,
    required this.scale,
    required this.opacity,
    required this.isTop,
    this.child,
    super.key,
  });

  final double offsetY;
  final double scale;
  final double opacity;

  /// The top card carries the caption, the shadow and the clay highlight; the ones
  /// underneath only suggest depth.
  final bool isTop;

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Transform.scale(
        // Horizontally only. Scaling both axes eats the whole point of the layer:
        // a card 447 pt tall shrunk by 4% loses ~9 pt of height, more than the
        // 8 pt it was shifted down by, so the stack collapses into one card. The
        // numbers from `screens.md` §1.2 describe a stack that peeks out below,
        // and this is what makes them do that at any card size.
        scaleX: scale,
        child: Opacity(
          opacity: opacity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isTop ? context.colors.surface : context.colors.surfaceAlt,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadii.radiusCard),
              ),
              boxShadow: isTop ? context.shadows.shadowCard : null,
              border: Border.all(
                // Top card: the clay highlight — a 1 pt inner edge that fakes an
                // inflated surface without a second shadow layer (§5).
                //
                // Layers underneath: the decorative `border` token. Without it the
                // stack is invisible in the light scheme — `surfaceAlt` at 45%
                // opacity over the warm gradient is the same colour as the
                // gradient, so the cards are there and nobody can see them.
                color: isTop
                    ? context.shadows.clayHighlight
                    : context.colors.border,
                // Flutter's default happens to be 1.0 as well, so the analyzer
                // calls this redundant. Keeping the token is the point: when the
                // design changes the width, this line must follow it.
                // ignore: avoid_redundant_argument_values
                width: AppShadows.clayHighlightWidth,
              ),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
