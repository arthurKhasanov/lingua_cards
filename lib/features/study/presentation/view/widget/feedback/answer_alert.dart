import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';

/// The plate that appears after an answer: an emoji, plus «Слово выучено» when the
/// answer finished a word.
///
/// **Never intercepts gestures** (rule 15): the next card can be swiped while the
/// plate is still on screen, so it is wrapped in `IgnorePointer` and kept out of
/// the card's area.
class AnswerAlert extends StatelessWidget {
  const AnswerAlert({
    required this.emoji,
    required this.learnedLabel,
    super.key,
  });

  final String emoji;

  /// «Слово выучено», or null for an ordinary answer. The plate grows to fit — the
  /// variant with the label is wider.
  final String? learnedLabel;

  @override
  Widget build(BuildContext context) {
    final String? label = learnedLabel;

    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusChip),
          ),
          boxShadow: context.shadows.shadowAlert,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(emoji, style: AppTypography.titleLarge),
              if (label != null) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                // Flexible, not fixed: the plate lives in the gap the header row
                // leaves it, and on a narrow iPhone «Слово выучено» is wider than
                // that gap. Wrapping to a second line is the only option that
                // neither clips the sentence nor pushes the plate onto the chip.
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.label.copyWith(
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Holds the plate on screen for `alertHold`, then takes it away.
///
/// A widget rather than a flag in the state: feedback is a one-shot event, and a
/// flag would fire again on the next rebuild.
///
/// It is a **slot**, not a wrapper: it occupies the middle of the header row and
/// the plate appears inside it, centred on whatever width the streak chip and the
/// close button leave over. Wrapping the header instead would let the plate be
/// wider than the gap and land on the chip — measured at ~52 pt of overlap for the
/// «Слово выучено» variant on a 375 pt screen. A slot cannot overflow what it is
/// given, so the label wraps instead of colliding (`screens.md` §2.5).
class AnswerAlertHost extends StatefulWidget {
  const AnswerAlertHost({super.key});

  @override
  State<AnswerAlertHost> createState() => AnswerAlertHostState();
}

class AnswerAlertHostState extends State<AnswerAlertHost> {
  Widget? _alert;

  /// The pending hide. Held in a field so it can be cancelled — leaving the screen
  /// mid-plate used to leave a live timer behind, which a widget test caught as
  /// "a Timer is still pending after the widget tree was disposed".
  Timer? _hide;

  /// Shows [alert] for `alertHold` and then removes it. A new call replaces the
  /// old plate instead of stacking a second one on top, and cancels the hide that
  /// belonged to the previous one.
  void show(Widget alert) {
    _hide?.cancel();
    setState(() => _alert = alert);

    _hide = Timer(AppDurations.alertHold + AppDurations.alertIn.duration, () {
      if (mounted) {
        setState(() => _alert = null);
      }
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Centred in the slot, and the slot is the free middle of the header row —
    // so the plate reads as a line of the header instead of a lid on the card.
    return Align(
      child: AnimatedSwitcher(
        duration: AppDurations.alertIn.duration,
        reverseDuration: AppDurations.alertOut.duration,
        switchInCurve: AppDurations.alertIn.curve,
        switchOutCurve: AppDurations.alertOut.curve,
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                // Slides down by `sm`, expressed as a fraction of the plate's
                // own height — the only way SlideTransition takes an offset.
                begin: const Offset(0, -0.4),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: _alert ?? const SizedBox.shrink(),
      ),
    );
  }
}
