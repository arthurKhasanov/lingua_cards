import 'package:flutter/material.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/theme/app_colors.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';

/// Short reads for things every widget needs.
///
/// There is deliberately no `context.text`: typography does not depend on the
/// scheme, so it is read as `AppTypography.wordPrimary` — a static const, whose
/// source is visible at the call site. Routing it through the context would only
/// hide where the value comes from.
extension BuildContextX on BuildContext {
  /// The 15 colour tokens of the active scheme.
  AppColors get colors => Theme.of(this).extension<AppColors>()!;

  /// Clay shadows of the active scheme.
  AppShadows get shadows => Theme.of(this).extension<AppShadows>()!;

  /// Interface strings. Not a single literal lives in a widget.
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// System "reduce motion".
  ///
  /// True means: drop what decorates, keep what answers the gesture. Which
  /// animation falls into which half is `design_tokens.md` §6 — the table is a
  /// per-screen rule, so it is applied at the call site, not here.
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
}
