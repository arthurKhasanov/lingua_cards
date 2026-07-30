import 'package:lingua_cards/features/settings/domain/value_object/app_theme_mode/app_theme_mode.dart';

/// The one setting the app has.
///
/// No `Result` here, unlike the vocabulary repositories. A theme that failed to
/// save is not something the user can act on and not something worth a message:
/// the app keeps drawing in the mode they picked, and the next launch falls back
/// to the system. Failures are logged where they happen.
abstract interface class SettingsRepository {
  AppThemeMode readThemeMode();

  Future<void> writeThemeMode(AppThemeMode mode);
}
