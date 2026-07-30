import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/di/injection.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/router/app_router.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/widget/app_shell.dart';
import 'package:lingua_cards/features/settings/domain/value_object/app_theme_mode/app_theme_mode.dart';
import 'package:lingua_cards/features/settings/presentation/controller/bloc/settings/settings_bloc.dart';
import 'package:lingua_cards/features/settings/presentation/view/model/theme_mode_view_model.dart';

class App extends StatelessWidget {
  App({super.key}) : _router = getIt<AppRouter>();

  final AppRouter _router;

  @override
  Widget build(BuildContext context) {
    // The settings bloc wraps `MaterialApp` rather than sitting under it: the
    // theme is an argument to the app, not something a screen inside it decides.
    return BlocProvider<SettingsBloc>.value(
      value: getIt<SettingsBloc>(),
      child: BlocSelector<SettingsBloc, SettingsState, AppThemeMode>(
        selector: (SettingsState state) => state.themeMode,
        builder: (BuildContext context, AppThemeMode mode) => _app(mode),
      ),
    );
  }

  Widget _app(AppThemeMode mode) {
    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) => 'Language Cards',
      theme: AppTheme.light,
      themeMode: mode.material,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router.config(),
      debugShowCheckedModeBanner: false,
      builder: (BuildContext context, Widget? child) {
        return AppShell(child: child ?? const SizedBox.shrink());
      },
    );
  }
}
