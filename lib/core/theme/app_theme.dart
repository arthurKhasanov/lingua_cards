import 'package:flutter/material.dart';
import 'package:lingua_cards/core/theme/app_colors.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';

/// `ThemeData` for both schemes.
///
/// The theme carries only what Flutter needs to hand widgets their defaults;
/// every value still comes from the token classes. Widgets read colours through
/// `context.colors`, not through `ColorScheme` — the token names are the ones
/// the design file uses, and translating them into Material slots would lose
/// that mapping.
final class AppTheme {
  const AppTheme._();

  static ThemeData get light =>
      _build(Brightness.light, AppColors.light, AppShadows.light);

  static ThemeData get dark =>
      _build(Brightness.dark, AppColors.dark, AppShadows.dark);

  static ThemeData _build(
    Brightness brightness,
    AppColors colors,
    AppShadows shadows,
  ) {
    return ThemeData(
      brightness: brightness,
      // Without this, Material hands iOS the Roboto text theme and Dynamic Type
      // goes with it. SF Pro is not the default just because the platform is.
      typography: Typography.material2021(platform: TargetPlatform.iOS),
      extensions: <ThemeExtension<dynamic>>[colors, shadows],
      // The gradient is painted by AppBackground, one widget shared by both
      // screens; an opaque scaffold would cover it.
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: colors.primary,
            brightness: brightness,
          ).copyWith(
            primary: colors.primary,
            onPrimary: colors.onPrimary,
            surface: colors.surface,
            onSurface: colors.textPrimary,
          ),
      textTheme: _textTheme(colors),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          textStyle: AppTypography.button,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AppRadii.radiusButton),
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          textStyle: AppTypography.button,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AppRadii.radiusButton),
            ),
          ),
        ),
      ),
    );
  }

  /// Material slots filled with our styles, so a stray `Text` without an
  /// explicit style still lands on a token instead of on Material defaults.
  static TextTheme _textTheme(AppColors colors) {
    return TextTheme(
      displayLarge: AppTypography.displayNumber.copyWith(
        color: colors.textPrimary,
      ),
      headlineLarge: AppTypography.wordPrimary.copyWith(
        color: colors.textPrimary,
      ),
      titleLarge: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
      titleMedium: AppTypography.translation.copyWith(
        color: colors.textPrimary,
      ),
      bodyLarge: AppTypography.body.copyWith(color: colors.textPrimary),
      labelLarge: AppTypography.button.copyWith(color: colors.textPrimary),
      labelMedium: AppTypography.label.copyWith(color: colors.textSecondary),
      bodySmall: AppTypography.footnote.copyWith(color: colors.textSecondary),
    );
  }
}
