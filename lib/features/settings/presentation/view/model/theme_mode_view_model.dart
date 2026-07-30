import 'package:flutter/material.dart';
import 'package:lingua_cards/features/settings/domain/value_object/app_theme_mode/app_theme_mode.dart';

/// Domain mode → what Flutter and the sheet need.
///
/// The mapping lives here and nowhere else: `AppThemeMode` may not import Flutter,
/// and a `switch` repeated at two call sites is a rule in two places.
extension AppThemeModeX on AppThemeMode {
  ThemeMode get material => switch (this) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };

  IconData get icon => switch (this) {
    AppThemeMode.system => Icons.brightness_auto_outlined,
    AppThemeMode.light => Icons.light_mode_outlined,
    AppThemeMode.dark => Icons.dark_mode_outlined,
  };
}
