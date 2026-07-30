import 'package:flutter/material.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';

/// Every word learned. Replaces the deck entirely.
///
/// Not a disabled button: offering an action that cannot be taken is worse than
/// offering none (`screens.md` §1.3). The numbers above stay — `50 · 0 · рекорд`.
class HomeAllLearnedPanel extends StatelessWidget {
  const HomeAllLearnedPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppRadii.radiusCard),
        ),
        boxShadow: context.shadows.shadowCard,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              context.l10n.homeAllLearnedTitle,
              textAlign: TextAlign.center,
              style: AppTypography.titleLarge.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.l10n.homeAllLearnedBody,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
