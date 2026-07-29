import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/theme/app_colors.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/core/widget/app_shell.dart';

void main() {
  group('AppShell', () {
    testWidgets('clamps the system text scale to textScaleClamp', (
      WidgetTester tester,
    ) async {
      late TextScaler scaler;

      await tester.pumpWidget(
        MediaQuery(
          // Well above the clamp: iOS Dynamic Type goes to 3.1x.
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MaterialApp(
            theme: AppTheme.light,
            home: AppShell(
              child: Builder(
                builder: (BuildContext context) {
                  scaler = MediaQuery.textScalerOf(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      // The pip strip has to stay on one line and the word must not be clipped,
      // so the scale stops at 1.3 no matter what the system asks for.
      expect(scaler.scale(10), 10 * AppTypography.textScaleClamp);
    });

    testWidgets('leaves a scale below the clamp untouched', (
      WidgetTester tester,
    ) async {
      late TextScaler scaler;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.15)),
          child: MaterialApp(
            theme: AppTheme.light,
            home: AppShell(
              child: Builder(
                builder: (BuildContext context) {
                  scaler = MediaQuery.textScalerOf(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      // The clamp is an upper bound, not a fixed size: below it the user's
      // setting is respected.
      expect(scaler.scale(10), closeTo(11.5, 0.001));
    });

    testWidgets('paints the background gradient above the route', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const AppShell(child: SizedBox.shrink()),
        ),
      );

      final DecoratedBox decorated = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(AppShell),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final BoxDecoration decoration = decorated.decoration as BoxDecoration;
      final LinearGradient gradient = decoration.gradient! as LinearGradient;

      expect(gradient.begin, Alignment.topLeft);
      expect(gradient.end, Alignment.bottomRight);
      expect(gradient.colors, <Color>[
        AppTheme.light.extension<AppColors>()!.bgGradientStart,
        AppTheme.light.extension<AppColors>()!.bgGradientEnd,
      ]);
    });
  });
}
