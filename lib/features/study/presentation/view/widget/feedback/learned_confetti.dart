import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';

/// Fireworks for a learned word: two sources at the bottom corners, upward.
///
/// Fires only for the first learned word in a run — ten fireworks a round would
/// devalue the effect (`product_spec.md` §7.4). The decision of *whether* is the
/// bloc's; this widget only knows how.
///
/// Four warm colours from the screen's own palette, green included, **red
/// excluded**: a celebration must not quote the colour of a mistake.
class LearnedConfetti extends StatefulWidget {
  const LearnedConfetti({super.key});

  @override
  State<LearnedConfetti> createState() => LearnedConfettiState();
}

class LearnedConfettiState extends State<LearnedConfetti> {
  late final ConfettiController _left = ConfettiController(
    duration: AppDurations.confetti,
  );
  late final ConfettiController _right = ConfettiController(
    duration: AppDurations.confetti,
  );

  /// Ignored under reduced motion: the plate still shows, only the fireworks are
  /// suppressed (`design_tokens.md` §6).
  void fire() {
    if (context.reduceMotion) {
      return;
    }
    _left.play();
    _right.play();
  }

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Color> colors = <Color>[
      context.colors.primary,
      context.colors.verdictTrue,
      context.colors.streak,
      context.colors.confettiAccent,
    ];

    // IgnorePointer: the next swipe must stay possible while particles fly
    // (rule 16).
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Align(
            alignment: Alignment.bottomLeft,
            child: ConfettiWidget(
              confettiController: _left,
              // Up and towards the centre.
              blastDirection: -pi / 3,
              emissionFrequency: 0.05,
              numberOfParticles: 12,
              gravity: 0.25,
              colors: colors,
            ),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: ConfettiWidget(
              confettiController: _right,
              blastDirection: -2 * pi / 3,
              emissionFrequency: 0.05,
              numberOfParticles: 12,
              gravity: 0.25,
              colors: colors,
            ),
          ),
        ],
      ),
    );
  }
}
