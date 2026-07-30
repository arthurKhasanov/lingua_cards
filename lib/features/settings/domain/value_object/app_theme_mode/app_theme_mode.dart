/// Which theme the app draws in.
///
/// Our own enum rather than Flutter's `ThemeMode`: the domain does not import
/// Flutter (`architecture.md` §2), and the stored value must not change meaning if
/// the framework ever renumbers its enum. The mapping to `ThemeMode` lives in
/// `presentation`.
enum AppThemeMode {
  /// Follows iOS. The default, and how every launch behaved before this setting
  /// existed.
  system('system'),

  light('light'),

  dark('dark');

  const AppThemeMode(this.storageKey);

  /// What goes into the box: a string, not the index. Reordering the enum would
  /// otherwise silently repaint everyone's app.
  final String storageKey;

  static AppThemeMode fromStorage(Object? raw) {
    return AppThemeMode.values.firstWhere(
      (AppThemeMode mode) => mode.storageKey == raw,
      // Unknown or absent reads as «follow the system» — the behaviour the app
      // had before the setting existed.
      orElse: () => AppThemeMode.system,
    );
  }
}
