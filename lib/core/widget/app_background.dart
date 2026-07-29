import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';

/// The screen background: one static gradient, `topLeft → bottomRight`.
///
/// Mounted **once**, above the router in `app.dart`, and not per screen. Both
/// screens share the same two stops, and that is what lets the deck lift read as
/// one movement instead of two: the transition never rebuilds the background.
///
/// It does not animate, drift or carry meaning — the whole dynamic colour range
/// belongs to the verdict overlay (`design_tokens.md`, rule 2). Floating blobs
/// are explicitly out of scope.
class AppBackground extends StatelessWidget {
  const AppBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            context.colors.bgGradientStart,
            context.colors.bgGradientEnd,
          ],
        ),
      ),
      child: child,
    );
  }
}
