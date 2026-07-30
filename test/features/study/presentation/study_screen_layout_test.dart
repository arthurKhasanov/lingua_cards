import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/router/hero_tags.dart';
import 'package:lingua_cards/core/theme/app_colors.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/widget/app_emoji.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/model/study_card_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/model/verdict_drag.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/app_bar/study_close_button.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card_area.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card_surface.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/swipe_card_stack.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_layer.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_overlay.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_sign.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/states/round_result_panel.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/answer/answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

class _FixedStudyBloc extends Bloc<StudyEvent, StudyState>
    implements StudyBloc {
  _FixedStudyBloc(super.initialState);

  @override
  Stream<StudySideEffect> get effects => const Stream<StudySideEffect>.empty();

  void setState(StudyState state) => emit(state);
}

StudyCard _card(int i) {
  return StudyCard(
    word: Word(id: 'w-$i', word: 'window', translation: 'окно'),
    proposedTranslation: 'окно',
    isTranslationCorrect: true,
  );
}

Answer _answer(StudyCard card) {
  return Answer(
    card: card,
    verdict: Verdict.translationCorrect,
    isCorrect: true,
  );
}

Widget _app(Widget child, {StudyState? state}) {
  return MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('ru'),
    home: BlocProvider<StudyBloc>(
      create: (_) => _FixedStudyBloc(state ?? const StudyLoading()),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  group('VerdictLayer', () {
    testWidgets('draws nothing while the card rests', (
      WidgetTester tester,
    ) async {
      final ValueNotifier<VerdictDrag> drag = ValueNotifier<VerdictDrag>(
        const VerdictDrag.resting(),
      );
      addTearDown(drag.dispose);

      await tester.pumpWidget(
        _app(
          Stack(
            children: <Widget>[
              Positioned.fill(child: VerdictLayer(drag: drag)),
            ],
          ),
        ),
      );

      // At rest the screen says nothing about a judgement that has not been made.
      expect(find.byType(VerdictOverlay), findsNothing);
      expect(find.byType(VerdictSign), findsNothing);
    });

    testWidgets('the overlay comes from the screen edge, not from the card', (
      WidgetTester tester,
    ) async {
      final ValueNotifier<VerdictDrag> drag = ValueNotifier<VerdictDrag>(
        const VerdictDrag.resting(),
      );
      addTearDown(drag.dispose);

      await tester.pumpWidget(
        _app(
          Stack(
            children: <Widget>[
              Positioned.fill(child: VerdictLayer(drag: drag)),
            ],
          ),
        ),
      );

      drag.value = const VerdictDrag(
        tension: 0.5,
        side: Verdict.translationCorrect,
      );
      await tester.pump();

      final Size screen = tester.getSize(find.byType(MaterialApp));
      final Rect overlay = tester.getRect(find.byType(VerdictOverlay));

      // The layer spans the whole screen and is flush with the pulled edge: the
      // revision moved the overlay out of the card, and a strip inside it would be
      // neither as tall as the screen nor touching its edge. The painted arc lives
      // inside this box; its depth is asserted in `study_widgets_test.dart`.
      expect(overlay.height, screen.height);
      expect(overlay.right, screen.width);
      expect(overlay.left, 0);
    });

    testWidgets('the sign appears on the side being pulled', (
      WidgetTester tester,
    ) async {
      final ValueNotifier<VerdictDrag> drag = ValueNotifier<VerdictDrag>(
        const VerdictDrag.resting(),
      );
      addTearDown(drag.dispose);

      await tester.pumpWidget(
        _app(
          Stack(
            children: <Widget>[
              Positioned.fill(child: VerdictLayer(drag: drag)),
            ],
          ),
        ),
      );

      drag.value = const VerdictDrag(
        tension: 1,
        side: Verdict.translationFalse,
      );
      await tester.pump();

      final Size screen = tester.getSize(find.byType(MaterialApp));
      expect(find.text(AppEmoji.thumbsDown), findsOneWidget);
      expect(find.text(AppEmoji.thumbsUp), findsNothing);
      // Left drag, left glyph: the side is the meaning, and a sign opposite the
      // finger would invert the mechanic (rule 3).
      expect(
        tester.getCenter(find.text(AppEmoji.thumbsDown)).dx,
        lessThan(screen.width / 2),
      );

      drag.value = const VerdictDrag(
        tension: 1,
        side: Verdict.translationCorrect,
      );
      await tester.pump();

      expect(
        tester.getCenter(find.text(AppEmoji.thumbsUp)).dx,
        greaterThan(screen.width / 2),
      );
    });
  });

  group('StudyCardArea', () {
    Future<_FixedStudyBloc> pumpArea(WidgetTester tester) async {
      final ValueNotifier<VerdictDrag> drag = ValueNotifier<VerdictDrag>(
        const VerdictDrag.resting(),
      );
      final _FixedStudyBloc bloc = _FixedStudyBloc(const StudyLoading());
      addTearDown(drag.dispose);
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: BlocProvider<StudyBloc>.value(
            value: bloc,
            child: Scaffold(
              body: StudyCardArea(drag: drag, onDone: () {}),
            ),
          ),
        ),
      );
      await tester.pump();
      return bloc;
    }

    testWidgets('while the round is being built the hero already has a card', (
      WidgetTester tester,
    ) async {
      await pumpArea(tester);

      // Without a surface here the flight from the deck would land on nothing and
      // the lift would read as a jump.
      expect(find.byType(StudyCardSurface), findsOneWidget);
      final Hero hero = tester.widget<Hero>(find.byType(Hero));
      expect(hero.tag, HeroTags.studyCard);
    });

    testWidgets('exactly one hero carries the tag in every phase', (
      WidgetTester tester,
    ) async {
      final List<StudyCard> cards = List<StudyCard>.generate(Round.size, _card);
      final _FixedStudyBloc bloc = await pumpArea(tester);

      expect(find.byType(Hero), findsOneWidget);

      bloc.setState(
        StudyInProgress(
          round: Round(cards: cards),
          progressByWordId: const <String, int>{},
          streak: const Streak.initial(),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(Hero), findsOneWidget);
      expect(find.byType(SwipeCardStack), findsOneWidget);

      bloc.setState(
        StudyRoundResult(
          round: Round(cards: cards, answers: cards.map(_answer).toList()),
          progressByWordId: const <String, int>{},
          streak: const Streak.initial(),
        ),
      );
      await tester.pumpAndSettle();

      // Two heroes sharing one tag on screen is a framework error, and the flight
      // from home arrives while the round is still being read from the box.
      expect(find.byType(Hero), findsOneWidget);
      expect(find.byType(RoundResultPanel), findsOneWidget);
      expect(find.byType(SwipeCardStack), findsNothing);
    });
  });

  group('StudyCloseButton', () {
    testWidgets('taps out of the round and keeps a full tap target', (
      WidgetTester tester,
    ) async {
      int closed = 0;
      await tester.pumpWidget(
        _app(Center(child: StudyCloseButton(onClose: () => closed++))),
      );

      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);
      final Size size = tester.getSize(find.byType(StudyCloseButton));
      expect(size.width, AppSpacing.minTapTarget);
      expect(size.height, AppSpacing.minTapTarget);

      await tester.tap(find.byType(StudyCloseButton));
      await tester.pump();

      expect(closed, 1);
    });
  });

  group('WordProgressChecks', () {
    testWidgets('a filled tick is green, an empty one is not filled at all', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Center(
            child: SizedBox(
              width: 300,
              height: 400,
              child: StudyCardWidget(
                model: StudyCardViewModel(
                  word: 'window',
                  proposedTranslation: 'окно',
                  filledTicks: 2,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Iterable<AnimatedContainer> ticks = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
      final List<Color?> colors = ticks
          .map(
            (AnimatedContainer tick) =>
                (tick.decoration as BoxDecoration?)?.color,
          )
          .toList();

      // Green as of the 2026-07-30 revision: the verdict overlay left the card, so
      // nothing green remains here to confuse a tick with.
      expect(
        colors.where((Color? c) => c == AppColors.light.verdictTrue).length,
        2,
      );
      expect(colors.where((Color? c) => c == null).length, 1);
      // And never red: a wrong answer leaves the ticks alone (rule 6).
      expect(colors, isNot(contains(AppColors.light.verdictFalse)));
    });
  });
}
