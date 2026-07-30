import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/di/injection.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/settings/domain/value_object/app_theme_mode/app_theme_mode.dart';
import 'package:lingua_cards/features/settings/presentation/controller/bloc/settings/settings_bloc.dart';
import 'package:lingua_cards/features/settings/presentation/view/model/theme_mode_view_model.dart';

/// The theme picker: three rows, the chosen one ticked.
///
/// A sheet rather than a screen, and three rows rather than a two-state switch:
/// «follow the system» is a real answer and the one most people want, and a
/// switch cannot say it (`screens.md` §1.4).
///
/// The choice applies while the sheet is open — the app repaints under it. That
/// is the point of picking a theme: you want to see it, not to confirm it.
class ThemeModeSheet extends StatelessWidget {
  const ThemeModeSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      // The gradient lives above the router, so the sheet must let it through
      // rather than paint its own ground.
      backgroundColor: Colors.transparent,
      builder: (BuildContext _) => const ThemeModeSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The bloc is a container singleton: the sheet is built by the navigator,
    // above every provider a route puts in the tree.
    return BlocProvider<SettingsBloc>.value(
      value: getIt<SettingsBloc>(),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadii.radiusCard),
              ),
              boxShadow: context.shadows.shadowAlert,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Text(
                      context.l10n.settingsThemeTitle,
                      style: AppTypography.button.copyWith(
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                  for (final AppThemeMode mode in AppThemeMode.values)
                    _ThemeModeRow(mode: mode),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice. Reads the current mode itself rather than taking it from the
/// sheet, so picking rebuilds three rows and not the whole sheet.
class _ThemeModeRow extends StatelessWidget {
  const _ThemeModeRow({required this.mode});

  final AppThemeMode mode;

  String _label(BuildContext context) => switch (mode) {
    AppThemeMode.system => context.l10n.settingsThemeSystem,
    AppThemeMode.light => context.l10n.settingsThemeLight,
    AppThemeMode.dark => context.l10n.settingsThemeDark,
  };

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SettingsBloc, SettingsState, bool>(
      selector: (SettingsState state) => state.themeMode == mode,
      builder: (BuildContext context, bool isSelected) {
        return Semantics(
          selected: isSelected,
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.read<SettingsBloc>().add(
              SettingsThemeModeChanged(mode),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    mode.icon,
                    size: AppSpacing.xl,
                    color: context.colors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      _label(context),
                      style: AppTypography.body.copyWith(
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                  // The tick appears and disappears rather than the row changing
                  // colour: colour would have to compete with the theme the row
                  // is about.
                  AnimatedOpacity(
                    opacity: isSelected ? 1 : 0,
                    duration: AppDurations.fast.duration,
                    curve: AppDurations.fast.curve,
                    child: Icon(
                      CupertinoIcons.checkmark_alt,
                      size: AppSpacing.xl,
                      color: context.colors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
