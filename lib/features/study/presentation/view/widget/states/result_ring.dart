import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';

/// The result ring: the share of correct answers, filled clockwise from 12.
///
/// The unfilled part stays the track — **there is no red here**. The percentage is
/// not "how wrong you were"; red belongs to the pips, where it points at a
/// specific card (`screens.md` §2.6).
class ResultRing extends StatelessWidget {
  const ResultRing({required this.fraction, required this.child, super.key});

  final double fraction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget ring = CustomPaint(
      painter: _RingPainter(
        fraction: fraction,
        track: context.colors.indicatorBorder.withValues(alpha: 0.3),
        fill: context.colors.verdictTrue,
      ),
      child: Center(child: child),
    );

    return SizedBox(
      width: AppSpacing.ringDiameter,
      height: AppSpacing.ringDiameter,
      child: context.reduceMotion
          ? ring
          : TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: fraction),
              duration: AppDurations.ringFill.duration,
              curve: AppDurations.ringFill.curve,
              builder: (BuildContext context, double value, Widget? _) {
                return CustomPaint(
                  painter: _RingPainter(
                    fraction: value,
                    track: context.colors.indicatorBorder.withValues(
                      alpha: 0.3,
                    ),
                    fill: context.colors.verdictTrue,
                  ),
                  child: Center(child: child),
                );
              },
            ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.fraction,
    required this.track,
    required this.fill,
  });

  final double fraction;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Rect.fromLTWH(
      AppSpacing.ringStroke / 2,
      AppSpacing.ringStroke / 2,
      size.width - AppSpacing.ringStroke,
      size.height - AppSpacing.ringStroke,
    );

    final Paint trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSpacing.ringStroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, 2 * pi, false, trackPaint);

    if (fraction <= 0) {
      return;
    }
    final Paint fillPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSpacing.ringStroke
      ..strokeCap = StrokeCap.round
      ..color = fill;
    // From twelve o'clock, clockwise.
    canvas.drawArc(rect, -pi / 2, 2 * pi * fraction, false, fillPaint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.track != track ||
        oldDelegate.fill != fill;
  }
}
