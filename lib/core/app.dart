import 'package:flutter/material.dart';
import 'package:lingua_cards/core/di/injection.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/router/app_router.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/widget/app_shell.dart';

class App extends StatelessWidget {
  App({super.key}) : _router = getIt<AppRouter>();

  final AppRouter _router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) => 'Language Cards',
      theme: AppTheme.light,
      // themeMode is left at its default, ThemeMode.system: the theme follows
      // the system and there is no in-app switch.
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
