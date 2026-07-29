import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/theme/app_colors.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';

void main() {
  group('AppTheme', () {
    test('carries both token extensions in both schemes', () {
      // Widgets read colours as `context.colors` — a missing extension would
      // turn that into a null assertion on the first frame, not a compile error.
      expect(AppTheme.light.extension<AppColors>(), AppColors.light);
      expect(AppTheme.light.extension<AppShadows>(), AppShadows.light);
      expect(AppTheme.dark.extension<AppColors>(), AppColors.dark);
      expect(AppTheme.dark.extension<AppShadows>(), AppShadows.dark);
    });

    test('uses the iOS typography, not the Material default', () {
      // Without this, Material hands iOS the Roboto text theme and Dynamic Type
      // goes with it. The check is on the theme, because nothing on screen would
      // fail — it would just be the wrong font.
      final Typography expected = Typography.material2021(
        platform: TargetPlatform.iOS,
      );

      expect(AppTheme.light.typography.black, expected.black);
      expect(AppTheme.dark.typography.white, expected.white);
    });

    test('leaves the scaffold transparent so AppBackground shows through', () {
      expect(AppTheme.light.scaffoldBackgroundColor, Colors.transparent);
      expect(AppTheme.dark.scaffoldBackgroundColor, Colors.transparent);
    });

    test('fills Material text slots with our styles', () {
      expect(
        AppTheme.light.textTheme.headlineLarge?.fontSize,
        AppTypography.wordPrimary.fontSize,
      );
      expect(
        AppTheme.light.textTheme.displayLarge?.color,
        AppColors.light.textPrimary,
      );
    });
  });

  group('AppColors', () {
    test('dark scheme inverts the text on primary', () {
      // The dark scheme is not the light one with a filter: text on the button
      // is dark there, and getting this backwards fails contrast silently.
      expect(AppColors.light.onPrimary, const Color(0xFFFFFFFF));
      expect(AppColors.dark.onPrimary, const Color(0xFF241812));
    });
  });
}
