import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/features/settings/application/repository/settings_repository.dart';
import 'package:lingua_cards/features/settings/domain/value_object/app_theme_mode/app_theme_mode.dart';

part 'settings_event.dart';
part 'settings_state.dart';

/// The chosen theme mode, and nothing else.
///
/// A singleton in the container rather than one per screen: it sits above the
/// router, because `MaterialApp` needs the value to build at all. A bloc created
/// with the sheet would repaint the app only while the sheet is open.
///
/// The starting value is read in the constructor, not through an event. Reading
/// one string from an open box is synchronous, and an initial `loading` state
/// here would mean one frame of the app drawn in the wrong theme.
@lazySingleton
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({required SettingsRepository settings})
    : _settings = settings,
      super(SettingsState(themeMode: settings.readThemeMode())) {
    // sequential: two taps in the sheet are two writes, and they must land in
    // the order they were made.
    on<SettingsThemeModeChanged>(_onThemeModeChanged, transformer: sequential());
  }

  final SettingsRepository _settings;

  Future<void> _onThemeModeChanged(
    SettingsThemeModeChanged event,
    Emitter<SettingsState> emit,
  ) async {
    // Emit first, write second: the repaint is what the user asked for, and it
    // must not wait on a box. A failed write loses the choice at the next launch
    // and nothing else.
    emit(SettingsState(themeMode: event.mode));
    await _settings.writeThemeMode(event.mode);
  }
}
