import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';

/// The way out of a round, top right — opposite the streak chip.
///
/// Added 2026-07-30: until the tenth answer the only exits were the system back
/// swipe and finishing the round, and neither is visible. A round is not a
/// commitment — pools and progress are written after every answer inside
/// `vocabulary`, so leaving costs the round and nothing else.
///
/// Glass, like the chip and the pip strip: a coloured glyph straight on the
/// gradient does not hold its contrast (`design_tokens.md`, rule 3). Round rather
/// than a rounded square, so it does not read as a fourth card.
class StudyCloseButton extends StatefulWidget {
  const StudyCloseButton({required this.onClose, super.key});

  /// Navigation belongs to the composition, not to this widget.
  final VoidCallback onClose;

  @override
  State<StudyCloseButton> createState() => _StudyCloseButtonState();
}

class _StudyCloseButtonState extends State<StudyCloseButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.studyCloseButton,
      child: GestureDetector(
        onTap: widget.onClose,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          // Press changes scale only — layout bounds do not move (§6).
          scale: _isPressed ? AppDurations.pressScale : 1,
          duration: AppDurations.pressFeedback.duration,
          curve: AppDurations.pressFeedback.curve,
          child: ClipRRect(
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.radiusFull),
            ),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: AppShadows.glassBlurSigma,
                sigmaY: AppShadows.glassBlurSigma,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.surfaceGlass,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppRadii.radiusFull),
                  ),
                  boxShadow: context.shadows.shadowChip,
                ),
                child: SizedBox(
                  // The full tap target, not the glyph's own size
                  // (`product_spec.md` §13).
                  width: AppSpacing.minTapTarget,
                  height: AppSpacing.minTapTarget,
                  child: Center(
                    child: Icon(
                      CupertinoIcons.xmark,
                      size: AppSpacing.lg,
                      color: context.colors.textSecondary,
                    ),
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
