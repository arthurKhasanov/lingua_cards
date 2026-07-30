part of 'settings_bloc.dart';

/// One state, always loaded.
///
/// Not `sealed` with variants, unlike the other blocs: there is no failure to
/// distinguish — a theme that could not be read is the system theme — and no
/// loading, because the value is read synchronously before the first frame.
final class SettingsState extends Equatable {
  const SettingsState({required this.themeMode});

  final AppThemeMode themeMode;

  @override
  List<Object?> get props => [themeMode];
}
