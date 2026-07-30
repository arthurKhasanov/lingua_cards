import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';

/// One card of the stack.
///
/// All three layers are the same colour — `surface`, the colour of a real card —
/// and fully opaque. Depth comes from shadow and edge, not from fading the cards
/// into the background: a translucent card over the warm gradient *becomes* the
/// gradient, and then the stack is there but nobody can see it.
///
/// Everything the widget needs is configuration — offset, width scale, whether it
/// is the top one — and none of it comes from the bloc, so the constructor is the
/// right channel (`screens.md` §1.2 holds the numbers).
class DeckCardLayer extends StatelessWidget {
  const DeckCardLayer({
    required this.offsetY,
    required this.scale,
    required this.isTop,
    this.child,
    super.key,
  });

  final double offsetY;
  final double scale;

  /// The top card carries the caption, the full card shadow and the clay
  /// highlight; the ones underneath carry the shorter chip shadow.
  final bool isTop;

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Transform.scale(
        // Horizontally only. Scaling both axes eats the whole point of the layer:
        // a card 447 pt tall shrunk by 4% loses ~9 pt of height, more than the
        // 8 pt it is shifted by, so the stack collapses into one card.
        scaleX: scale,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.radiusCard),
            ),
            // shadowCard under the top one, shadowChip under the rest: three
            // wide 32 pt blurs stacked on top of each other turn into one grey
            // smudge, while the short dense chip shadow draws the edge that
            // separates one white card from the next.
            boxShadow: isTop
                ? context.shadows.shadowCard
                : context.shadows.shadowChip,
            border: Border.all(
              // The same `border` on every layer, face card included (revision
              // 2026-07-30, founder's call). The face card used to carry the clay
              // highlight — a near-white inner edge — and next to the outlined
              // cards behind it that read as a missing edge rather than as an
              // inflated surface. White on white needs a line, and the card in
              // front needs it most.
              color: context.colors.border,
              // Flutter's default happens to be 1.0 as well, so the analyzer
              // calls this redundant. Keeping the token is the point: when the
              // design changes the width, this line must follow it.
              // ignore: avoid_redundant_argument_values
              width: AppShadows.hairline,
            ),
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}
