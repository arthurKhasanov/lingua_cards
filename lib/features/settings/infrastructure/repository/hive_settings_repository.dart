import 'dart:developer';

import 'package:hive/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/storage/hive_boxes.dart';
import 'package:lingua_cards/features/settings/application/repository/settings_repository.dart';
import 'package:lingua_cards/features/settings/domain/value_object/app_theme_mode/app_theme_mode.dart';

/// The theme mode in the `settings` box.
///
/// Read synchronously and without a cache: it is one string, read once at
/// startup and again only when the user opens the sheet. A cache here would be
/// two sources of truth for a value that changes about once in an install.
@LazySingleton(as: SettingsRepository)
class HiveSettingsRepository implements SettingsRepository {
  HiveSettingsRepository(this._boxes);

  static const String themeModeKey = 'theme_mode';

  final HiveBoxes _boxes;

  Box<dynamic>? get _box => _boxes.settings;

  @override
  AppThemeMode readThemeMode() {
    return AppThemeMode.fromStorage(_box?.get(themeModeKey));
  }

  @override
  Future<void> writeThemeMode(AppThemeMode mode) async {
    final Box<dynamic>? box = _box;
    if (box == null) {
      return;
    }

    try {
      await box.put(themeModeKey, mode.storageKey);
    } on Object catch (error, stackTrace) {
      // Logged, never surfaced: the theme is already applied on screen, and the
      // only loss is that the next launch forgets it.
      log(
        'writing the theme mode failed',
        name: 'HiveSettingsRepository',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
