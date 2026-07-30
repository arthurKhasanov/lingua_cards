import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';

/// The card as a surface: colour, radius, shadow, clay edge — and nothing else.
///
/// Extracted so the same surface can appear with no content on it. While the round
/// is being built there is no card to show yet, and an empty surface in its place
/// is what gives the `Hero` from the home deck somewhere to land: without it the
/// flight would end on a zero-sized target and the lift would collapse into a
/// jump. The surface also stays underneath the round result, so the panel does not
/// fade in over a hole.
class StudyCardSurface extends StatelessWidget {
  const StudyCardSurface({this.child, super.key});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppRadii.radiusCard),
        ),
        boxShadow: context.shadows.shadowCard,
        border: Border.all(
          // `border`, not the clay highlight: this is the deck's face card after
          // the flight, and the two ends of a `Hero` may not disagree about the
          // edge they draw (revision 2026-07-30).
          color: context.colors.border,
          // ignore: avoid_redundant_argument_values
          width: AppShadows.hairline,
        ),
      ),
      child: child,
    );
  }
}
