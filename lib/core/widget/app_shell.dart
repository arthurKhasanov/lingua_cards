import 'package:flutter/material.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/core/widget/app_background.dart';

/// Everything that wraps every route, in one place.
///
/// Lives above the router, mounted once by `MaterialApp.builder`: the gradient
/// must survive a route change, and the text scale clamp is one app-wide rule
/// rather than a habit each widget has to remember.
///
/// A named widget instead of a closure inside `builder` so it can be pumped in a
/// test without standing up the DI container.
class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppTypography.textScaleClamp,
      child: AppBackground(child: child),
    );
  }
}
