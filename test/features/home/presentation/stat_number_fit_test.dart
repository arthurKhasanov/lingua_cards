import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/home_stats_row.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/vocabulary_stats/vocabulary_stats.dart';

/// Serves a fixed state.
class _FixedStatisticsBloc extends Bloc<StatisticsEvent, StatisticsState>
    implements StatisticsBloc {
  _FixedStatisticsBloc(super.initialState);
}

/// The narrowest iPhone in the supported set.
const Size _seSize = Size(375, 667);

Future<void> _pumpRow(
  WidgetTester tester, {
  required VocabularyStats stats,
  double textScale = 1,
}) async {
  tester.view.physicalSize = _seSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        home: BlocProvider<StatisticsBloc>(
          create: (_) => _FixedStatisticsBloc(StatisticsLoaded(stats: stats)),
          child: const Scaffold(
            body: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.screenPaddingH,
              ),
              child: HomeStatsRow(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// How much the number had to shrink to fit: 1.0 means it was left alone.
///
/// Measured as the ratio between the box the number occupies on screen and the
/// size the text would have unscaled. `getTransformTo` is no use here — a
/// `FittedBox` scales its child while painting, so the transform reads as identity
/// even when the glyphs are half the size.
double _fitScale(WidgetTester tester, String text) {
  final RenderBox unscaled = tester.renderObject<RenderBox>(find.text(text));
  final RenderBox onScreen = tester.renderObject<RenderBox>(
    find.ancestor(of: find.text(text), matching: find.byType(FittedBox)).first,
  );
  return onScreen.size.width / unscaled.size.width;
}

/// Width the number actually occupies on screen.
double _paintedWidth(WidgetTester tester, String text) {
  return tester
      .renderObject<RenderBox>(
        find.ancestor(of: find.text(text), matching: find.byType(FittedBox)).first,
      )
      .size
      .width;
}

/// The arithmetic is written out rather than hardcoded, so the next change to the
/// row moves it too — «Изучаю» left and the current streak arrived on 2026-07-30
/// without this constant needing a thought.
const int _chipCount = 3;

double get _chipInnerWidth {
  const double gaps = (_chipCount - 1) * AppSpacing.md;
  final double chip =
      (_seSize.width - 2 * AppSpacing.screenPaddingH - gaps) / _chipCount;
  return chip - 2 * AppSpacing.sm;
}

void main() {
  group('stat numbers fit the chip on the narrowest iPhone', () {
    testWidgets('the everyday maximum, 50 learned', (
      WidgetTester tester,
    ) async {
      // Two digits of displayNumber are 88 pt against 87.7 pt of room: this is
      // the case that made the scale-down necessary, not a hypothetical one.
      await _pumpRow(
        tester,
        stats: const VocabularyStats(
          learned: 50,
          learning: 0,
          currentStreak: 0,
          correct: 0,
          wrong: 0,
          bestStreak: 12,
          total: 50,
        ),
      );

      expect(_paintedWidth(tester, '50'), lessThanOrEqualTo(_chipInnerWidth));
      expect(_paintedWidth(tester, '12'), lessThanOrEqualTo(_chipInnerWidth));
      // Shrunk, but only just: 88 pt into 87.7 pt is a 0.4% reduction nobody sees.
      expect(_fitScale(tester, '50'), closeTo(0.996, 0.01));
    });

    testWidgets('a four-digit streak record', (WidgetTester tester) async {
      // «Выучено» and «Изучаю» are bounded by the dictionary; the record is
      // bounded by nothing, so it is the one that can grow this long.
      await _pumpRow(
        tester,
        stats: const VocabularyStats(
          learned: 50,
          learning: 0,
          currentStreak: 0,
          correct: 0,
          wrong: 0,
          bestStreak: 1000,
          total: 50,
        ),
      );

      expect(_paintedWidth(tester, '1000'), lessThanOrEqualTo(_chipInnerWidth));
      // It shrinks, and how far is a consequence of the row: with three chips it
      // came out at half size, with two at ~0.82. The rule under test is «it fits
      // and is not clipped», so the assertion is the direction, not the number.
      final double scale = _fitScale(tester, '1000');
      expect(scale, lessThan(1));
      expect(scale, greaterThan(0.4));
    });

    testWidgets('four digits at the maximum text scale', (
      WidgetTester tester,
    ) async {
      await _pumpRow(
        tester,
        stats: const VocabularyStats(
          learned: 50,
          learning: 0,
          currentStreak: 0,
          correct: 0,
          wrong: 0,
          bestStreak: 1000,
          total: 50,
        ),
        textScale: AppTypography.textScaleClamp,
      );

      expect(_paintedWidth(tester, '1000'), lessThanOrEqualTo(_chipInnerWidth));
    });

    testWidgets('a single digit is not shrunk at all', (
      WidgetTester tester,
    ) async {
      await _pumpRow(
        tester,
        stats: const VocabularyStats(
          learned: 7,
          learning: 0,
          currentStreak: 0,
          correct: 0,
          wrong: 0,
          bestStreak: 4,
          total: 50,
        ),
      );

      // scaleDown only ever shrinks: a short number keeps the full 44 pt.
      expect(_fitScale(tester, '7'), 1);
    });
  });
}
