import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/features/settings/application/repository/settings_repository.dart';
import 'package:lingua_cards/features/settings/domain/value_object/app_theme_mode/app_theme_mode.dart';
import 'package:lingua_cards/features/settings/presentation/controller/bloc/settings/settings_bloc.dart';
import 'package:lingua_cards/features/settings/presentation/view/model/theme_mode_view_model.dart';

class _FakeSettingsRepository implements SettingsRepository {
  _FakeSettingsRepository([this.stored = AppThemeMode.system]);

  AppThemeMode stored;
  int writes = 0;

  @override
  AppThemeMode readThemeMode() => stored;

  @override
  Future<void> writeThemeMode(AppThemeMode mode) async {
    writes++;
    stored = mode;
  }
}

void main() {
  group('AppThemeMode', () {
    test('round-trips through storage by key, not by index', () {
      for (final AppThemeMode mode in AppThemeMode.values) {
        expect(AppThemeMode.fromStorage(mode.storageKey), mode);
      }

      // The keys are the contract with the box. Reordering the enum must not
      // repaint anyone's app, which is exactly what storing the index would do.
      expect(AppThemeMode.system.storageKey, 'system');
      expect(AppThemeMode.light.storageKey, 'light');
      expect(AppThemeMode.dark.storageKey, 'dark');
    });

    test('anything unreadable means «follow the system»', () {
      // Absent, from an older build, or corrupted — all three are the state the
      // app had before the setting existed.
      expect(AppThemeMode.fromStorage(null), AppThemeMode.system);
      expect(AppThemeMode.fromStorage(''), AppThemeMode.system);
      expect(AppThemeMode.fromStorage(2), AppThemeMode.system);
      expect(AppThemeMode.fromStorage('sepia'), AppThemeMode.system);
    });

    test('maps onto Flutter without a second switch anywhere', () {
      expect(AppThemeMode.system.material, ThemeMode.system);
      expect(AppThemeMode.light.material, ThemeMode.light);
      expect(AppThemeMode.dark.material, ThemeMode.dark);
    });
  });

  group('SettingsBloc', () {
    test('starts on the stored mode, with no loading state to draw', () {
      // A loading state here would be one frame of the app in the wrong theme.
      final SettingsBloc bloc = SettingsBloc(
        settings: _FakeSettingsRepository(AppThemeMode.dark),
      );
      addTearDown(bloc.close);

      expect(bloc.state.themeMode, AppThemeMode.dark);
    });

    test('emits the choice and then writes it', () async {
      final _FakeSettingsRepository repository = _FakeSettingsRepository();
      final SettingsBloc bloc = SettingsBloc(settings: repository);
      addTearDown(bloc.close);

      final Future<AppThemeMode> emitted = bloc.stream
          .map((SettingsState state) => state.themeMode)
          .first;

      bloc.add(const SettingsThemeModeChanged(AppThemeMode.light));

      expect(await emitted, AppThemeMode.light);
      expect(repository.stored, AppThemeMode.light);
      expect(repository.writes, 1);
    });

    test('a failed write still leaves the app in the chosen theme', () async {
      // The repaint is what the user asked for; it must not wait on a box, and a
      // storage failure costs the choice at the next launch and nothing else.
      final SettingsBloc bloc = SettingsBloc(
        settings: _ThrowingSettingsRepository(),
      );
      addTearDown(bloc.close);

      final Future<AppThemeMode> emitted = bloc.stream
          .map((SettingsState state) => state.themeMode)
          .first;

      bloc.add(const SettingsThemeModeChanged(AppThemeMode.dark));

      expect(await emitted, AppThemeMode.dark);
      expect(bloc.state.themeMode, AppThemeMode.dark);
    });
  });
}

/// Stands in for an unavailable box.
class _ThrowingSettingsRepository implements SettingsRepository {
  @override
  AppThemeMode readThemeMode() => AppThemeMode.system;

  @override
  Future<void> writeThemeMode(AppThemeMode mode) async {}
}
