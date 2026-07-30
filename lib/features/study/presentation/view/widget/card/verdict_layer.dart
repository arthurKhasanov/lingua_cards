import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lingua_cards/features/study/presentation/view/model/verdict_drag.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_overlay.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_sign.dart';

/// The screen-wide answer to the gesture: colour from the edge, plus the sign.
///
/// Sits above the whole screen rather than inside the card (revision
/// 2026-07-30), which is why it is fed by a [ValueListenable] instead of the
/// gesture widget's `setState`: the drag reports a value per frame, and only these
/// two widgets have any business rebuilding that often. The swiper and the card
/// underneath are rebuilt once per answer.
class VerdictLayer extends StatelessWidget {
  const VerdictLayer({required this.drag, super.key});

  final ValueListenable<VerdictDrag> drag;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ValueListenableBuilder<VerdictDrag>(
        valueListenable: drag,
        builder: (BuildContext context, VerdictDrag value, Widget? child) {
          if (value.isResting) {
            return const SizedBox.shrink();
          }

          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              VerdictOverlay(tension: value.tension, verdict: value.side),
              VerdictSign(tension: value.tension, verdict: value.side),
            ],
          );
        },
      ),
    );
  }
}
