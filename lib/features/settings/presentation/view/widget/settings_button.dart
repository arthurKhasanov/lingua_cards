import 'package:flutter/cupertino.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/features/settings/presentation/view/widget/bottom_sheet/theme_mode_sheet.dart';

/// The gear on home, top left. Opens the theme sheet.
///
/// A glass circle of `minTapTarget`, the same object as the round's ✕ button on
/// the other screen — one shape for "a control that is not the content".
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.settingsTitle,
      child: GestureDetector(
        onTap: () => ThemeModeSheet.show(context),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.surfaceGlass,
            borderRadius: BorderRadius.circular(AppRadii.radiusFull),
            boxShadow: context.shadows.shadowChip,
          ),
          child: SizedBox.square(
            dimension: AppSpacing.minTapTarget,
            child: Icon(
              CupertinoIcons.gear_alt_fill,
              size: AppSpacing.lg,
              color: context.colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
