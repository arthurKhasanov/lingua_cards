import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/theme/app_colors.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';
import 'package:lingua_cards/features/home/presentation/view/model/home_stats_view_model.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/deck/deck_card_layer.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/deck/home_deck.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/states/home_all_learned_panel.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/home_accuracy_bar.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/home_stat_chip.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/rolling_number.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/vocabulary_stats/vocabulary_stats.dart';

/// Serves a fixed state: these tests are about the widgets, not about the bloc.
class _FixedStatisticsBloc extends Bloc<StatisticsEvent, StatisticsState>
    implements StatisticsBloc {
  _FixedStatisticsBloc(super.initialState);
}

Widget _wrap(
  Widget child, {
  required StatisticsState state,
  bool disableAnimations = false,
}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: BlocProvider<StatisticsBloc>(
        create: (_) => _FixedStatisticsBloc(state),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  group('HomeStatChip', () {
    testWidgets('shows the number and its caption', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HomeStatChip(kind: HomeStatKind.learned),
          state: const StatisticsLoaded(
            stats: VocabularyStats(
              learned: 12,
              learning: 0,
              currentStreak: 0,
              correct: 0,
              wrong: 0,
              bestStreak: 7,
              total: 50,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('12'), findsOneWidget);
      expect(find.text('Выучено'), findsOneWidget);
    });

    testWidgets('rolls up from zero to the value', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(
          const HomeStatChip(kind: HomeStatKind.bestStreak),
          state: const StatisticsLoaded(
            stats: VocabularyStats(
              learned: 12,
              learning: 0,
              currentStreak: 0,
              correct: 0,
              wrong: 0,
              bestStreak: 7,
              total: 50,
            ),
          ),
        ),
      );

      // First frame starts at zero, not at the final value.
      expect(find.text('0'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('reduced motion shows the final value at once', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HomeStatChip(kind: HomeStatKind.learned),
          state: const StatisticsLoaded(
            stats: VocabularyStats(
              learned: 12,
              learning: 0,
              currentStreak: 0,
              correct: 0,
              wrong: 0,
              bestStreak: 7,
              total: 50,
            ),
          ),
          disableAnimations: true,
        ),
      );

      // The roll-up is decoration, and decoration is what the setting turns off.
      expect(find.text('12'), findsOneWidget);
      expect(find.byType(TweenAnimationBuilder<int>), findsNothing);
    });

    testWidgets('first run shows zeros and does not animate', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HomeStatChip(kind: HomeStatKind.bestStreak),
          state: const StatisticsLoaded(stats: VocabularyStats.empty()),
        ),
      );

      // Rule 3: the zero is shown, not hidden behind a dash or an empty chip.
      expect(find.text('0'), findsOneWidget);
      expect(find.byType(TweenAnimationBuilder<int>), findsNothing);
      expect(find.byType(RollingNumber), findsOneWidget);
    });
  });

  group('HomeDeck', () {
    testWidgets('has three layers and the caption', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          HomeDeck(onOpen: () async {}),
          state: const StatisticsLoaded(stats: VocabularyStats.empty()),
        ),
      );

      expect(find.byType(DeckCardLayer), findsNWidgets(3));
      expect(find.text('Начать изучение'), findsOneWidget);
    });

    testWidgets('the layers behind the top card peek out above it', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          HomeDeck(onOpen: () async {}),
          state: const StatisticsLoaded(stats: VocabularyStats.empty()),
        ),
      );

      final List<DeckCardLayer> layers = tester
          .widgetList<DeckCardLayer>(find.byType(DeckCardLayer))
          .toList();
      final Iterable<DeckCardLayer> behind = layers.where(
        (DeckCardLayer layer) => !layer.isTop,
      );

      // Negative means up. The top card stays at zero.
      expect(behind, hasLength(2));
      expect(behind.every((DeckCardLayer layer) => layer.offsetY < 0), isTrue);
      expect(
        layers.singleWhere((DeckCardLayer layer) => layer.isTop).offsetY,
        0,
      );
    });

    testWidgets('the stack nudges upwards over time', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          HomeDeck(onOpen: () async {}),
          state: const StatisticsLoaded(stats: VocabularyStats.empty()),
        ),
      );

      double offsetOfDeepestLayer() {
        return tester
            .widgetList<DeckCardLayer>(find.byType(DeckCardLayer))
            .where((DeckCardLayer layer) => !layer.isTop)
            .map((DeckCardLayer layer) => layer.offsetY)
            .reduce((double a, double b) => a < b ? a : b);
      }

      final double atRest = offsetOfDeepestLayer();
      await tester.pump(AppDurations.deckNudgeRise.duration);
      final double atPeak = offsetOfDeepestLayer();

      // At the top of the jump the card sits exactly one nudge height higher —
      // the invitation to tap.
      expect(atPeak, lessThan(atRest));
      expect(atPeak, closeTo(atRest - AppSpacing.sm, 0.01));

      // Landing bounces rather than sliding back: `bounceOut` overshoots, so the
      // way down is not monotonic.
      final List<double> descent = <double>[];
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 52));
        descent.add(offsetOfDeepestLayer());
      }
      final bool wentBackUpAtLeastOnce = List<int>.generate(
        descent.length - 1,
        (int i) => i,
      ).any((int i) => descent[i + 1] < descent[i] - 0.01);
      expect(wentBackUpAtLeastOnce, isTrue);

      await tester.pump(AppDurations.deckNudgeCycle);
    });

    testWidgets('reduced motion keeps the stack still', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          HomeDeck(onOpen: () async {}),
          state: const StatisticsLoaded(stats: VocabularyStats.empty()),
          disableAnimations: true,
        ),
      );

      List<double> offsets() {
        return tester
            .widgetList<DeckCardLayer>(find.byType(DeckCardLayer))
            .map((DeckCardLayer layer) => layer.offsetY)
            .toList();
      }

      final List<double> before = offsets();
      await tester.pump(const Duration(milliseconds: 400));

      expect(offsets(), before);
    });

    testWidgets('a second tap during the transition is ignored', (
      WidgetTester tester,
    ) async {
      int opened = 0;

      await tester.pumpWidget(
        _wrap(
          HomeDeck(
            onOpen: () async {
              opened++;
              await Future<void>.delayed(const Duration(milliseconds: 300));
            },
          ),
          state: const StatisticsLoaded(stats: VocabularyStats.empty()),
        ),
      );

      await tester.tap(find.byType(HomeDeck));
      await tester.pump();
      await tester.tap(find.byType(HomeDeck));
      await tester.pump();

      // Two study screens on a double tap is the failure this guards against.
      expect(opened, 1);

      // pump, not pumpAndSettle: the deck nudges forever by design, so there is
      // no settled state to wait for.
      await tester.pump(const Duration(milliseconds: 400));
    });
  });

  group('HomeAccuracyBar', () {
    /// The green run of the bar, as a share of its width.
    double correctShare(WidgetTester tester) {
      final FractionallySizedBox fill = tester.widget<FractionallySizedBox>(
        find.descendant(
          of: find.byType(HomeAccuracyBar),
          matching: find.byType(FractionallySizedBox),
        ),
      );
      return fill.widthFactor!;
    }

    testWidgets('splits into right against wrong, not learned words', (
      WidgetTester tester,
    ) async {
      // Nothing is learned yet — a word takes three correct answers — and the
      // bar has to move anyway. This is the regression it was rewritten for.
      await tester.pumpWidget(
        _wrap(
          const HomeAccuracyBar(),
          state: const StatisticsLoaded(
            stats: VocabularyStats(
              learned: 0,
              learning: 4,
              currentStreak: 2,
              bestStreak: 2,
              correct: 30,
              wrong: 10,
              total: 50,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(correctShare(tester), closeTo(0.75, 0.001));
      // The same ratio the number beside it prints.
      expect(find.text('75% точность'), findsOneWidget);
    });

    testWidgets('before the first answer shows no verdict at all', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HomeAccuracyBar(),
          state: const StatisticsLoaded(stats: VocabularyStats.empty()),
        ),
      );
      await tester.pumpAndSettle();

      expect(correctShare(tester), 0);
      // Painting the track red would report a hundred percent of mistakes to
      // someone who has not answered.
      final ColoredBox track = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(HomeAccuracyBar),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(track.color, AppTheme.light.extension<AppColors>()!.border);
    });
  });

  group('HomeAllLearnedPanel', () {
    testWidgets('congratulates without offering a deck', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HomeAllLearnedPanel(),
          state: const StatisticsAllLearned(
            stats: VocabularyStats(
              learned: 50,
              learning: 0,
              currentStreak: 0,
              correct: 0,
              wrong: 0,
              bestStreak: 9,
              total: 50,
            ),
          ),
        ),
      );

      expect(find.text('Все 50 слов выучены'), findsOneWidget);
      expect(
        find.text('Больше учить нечего — и это хороший результат'),
        findsOneWidget,
      );
      // A disabled button would offer what cannot be done; there is no deck here.
      expect(find.byType(HomeDeck), findsNothing);
    });
  });
}
