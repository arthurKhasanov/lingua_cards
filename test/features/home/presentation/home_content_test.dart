import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';
import 'package:lingua_cards/features/home/presentation/view/model/home_stats_view_model.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/deck/deck_card_layer.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/deck/home_deck.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/states/home_all_learned_panel.dart';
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
              learning: 4,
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
              learning: 4,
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
              learning: 4,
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
          const HomeStatChip(kind: HomeStatKind.learning),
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

      await tester.pumpAndSettle(const Duration(milliseconds: 400));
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
