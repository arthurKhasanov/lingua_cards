import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/model/round_result_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/model/study_card_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_overlay.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/verdict_sign.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/word_progress_checks.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/progress_dots/round_progress_dot.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/progress_dots/round_progress_dots.dart';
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
}

StudyCard _card(int i, {bool isTranslationCorrect = true}) {
  return StudyCard(
    word: Word(id: 'w-$i', word: 'window', translation: 'окно'),
    proposedTranslation: isTranslationCorrect ? 'окно' : 'стул',
    isTranslationCorrect: isTranslationCorrect,
  );
}

Answer _answer(StudyCard card, {required bool isCorrect}) {
  return Answer(
    card: card,
    verdict: Verdict.translationCorrect,
    isCorrect: isCorrect,
  );
}

Widget _wrap(Widget child, {StudyState? state}) {
  return MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('ru'),
    home: BlocProvider<StudyBloc>(
      create: (_) => _FixedStudyBloc(state ?? const StudyLoading()),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('StudyCardWidget', () {
    testWidgets('shows the word, the translation and the ticks', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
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
      );
      await tester.pumpAndSettle();

      expect(find.text('window'), findsOneWidget);
      expect(find.text('окно'), findsOneWidget);
      // Three ticks always, two of them filled.
      expect(find.byType(WordProgressChecks), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.checkmark), findsNWidgets(2));
    });

    testWidgets('a learned word shows three ticks', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 300,
            height: 400,
            child: StudyCardWidget(
              model: StudyCardViewModel(
                word: 'window',
                proposedTranslation: 'окно',
                filledTicks: 3,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(CupertinoIcons.checkmark), findsNWidgets(3));
    });
  });

  group('VerdictSign', () {
    testWidgets('nothing at rest', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(const VerdictSign(tension: 0, verdict: null)),
      );

      // Revision 2026-07-30: the sign answers a gesture, it does not wait for one.
      expect(find.byIcon(CupertinoIcons.hand_thumbsup_fill), findsNothing);
      expect(find.byIcon(CupertinoIcons.hand_thumbsdown_fill), findsNothing);
    });

    testWidgets('pulling left shows the thumb down, on the left', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 300,
            height: 400,
            child: VerdictSign(tension: 1, verdict: Verdict.translationFalse),
          ),
        ),
      );

      expect(find.byIcon(CupertinoIcons.hand_thumbsdown_fill), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.hand_thumbsup_fill), findsNothing);

      // The side must match the direction of the pull; a sign appearing opposite
      // the finger would break the swipe semantics.
      final Offset sign = tester.getCenter(
        find.byIcon(CupertinoIcons.hand_thumbsdown_fill),
      );
      final Offset card = tester.getCenter(find.byType(VerdictSign));
      expect(sign.dx, lessThan(card.dx));
    });

    testWidgets('pulling right shows the thumb up, on the right', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 300,
            height: 400,
            child: VerdictSign(tension: 1, verdict: Verdict.translationCorrect),
          ),
        ),
      );

      final Offset sign = tester.getCenter(
        find.byIcon(CupertinoIcons.hand_thumbsup_fill),
      );
      final Offset card = tester.getCenter(find.byType(VerdictSign));
      expect(sign.dx, greaterThan(card.dx));
    });

    testWidgets('grows with the tension', (WidgetTester tester) async {
      double signWidth(double tension) {
        return tester
            .getSize(find.byIcon(CupertinoIcons.hand_thumbsup_fill))
            .width;
      }

      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 300,
            height: 400,
            child: VerdictSign(
              tension: 0.2,
              verdict: Verdict.translationCorrect,
            ),
          ),
        ),
      );
      final double small = signWidth(0.2);

      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 300,
            height: 400,
            child: VerdictSign(tension: 1, verdict: Verdict.translationCorrect),
          ),
        ),
      );
      final double full = signWidth(1);

      // Peaks exactly at the threshold, because it reads the same `t` as the tilt.
      expect(full, greaterThan(small));
    });
  });

  group('VerdictOverlay', () {
    testWidgets('nothing at rest, something under tension', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const VerdictOverlay(tension: 0, verdict: null)),
      );
      expect(find.byType(DecoratedBox), findsNothing);

      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 300,
            height: 400,
            child: VerdictOverlay(
              tension: 0.5,
              verdict: Verdict.translationCorrect,
            ),
          ),
        ),
      );
      expect(find.byType(DecoratedBox), findsWidgets);
    });
  });

  group('RoundProgressDots', () {
    testWidgets('one pip per card, coloured by the answers', (
      WidgetTester tester,
    ) async {
      final List<StudyCard> cards = List<StudyCard>.generate(
        Round.size,
        _card,
      );
      await tester.pumpWidget(
        _wrap(
          const RoundProgressDots(),
          state: StudyInProgress(
            round: Round(
              cards: cards,
              answers: <Answer>[
                _answer(cards[0], isCorrect: true),
                _answer(cards[1], isCorrect: false),
              ],
            ),
            progressByWordId: const <String, int>{},
            streak: const Streak.initial(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(RoundProgressDot), findsNWidgets(Round.size));
    });

    testWidgets('a short round gets a short strip', (
      WidgetTester tester,
    ) async {
      // Four cards means four pips, not ten with six placeholders
      // (`screens.md` §2.2).
      final List<StudyCard> cards = List<StudyCard>.generate(
        4,
        _card,
      );
      await tester.pumpWidget(
        _wrap(
          const RoundProgressDots(),
          state: StudyInProgress(
            round: Round(cards: cards),
            progressByWordId: const <String, int>{},
            streak: const Streak.initial(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(RoundProgressDot), findsNWidgets(4));
    });
  });

  group('RoundResultPanel', () {
    testWidgets('shows the score, the accuracy and both buttons', (
      WidgetTester tester,
    ) async {
      final List<StudyCard> cards = List<StudyCard>.generate(
        Round.size,
        _card,
      );
      await tester.pumpWidget(
        _wrap(
          RoundResultPanel(onDone: () {}),
          state: StudyRoundResult(
            round: Round(
              cards: cards,
              answers: <Answer>[
                for (int i = 0; i < Round.size; i++)
                  _answer(cards[i], isCorrect: i < 8),
              ],
            ),
            progressByWordId: const <String, int>{},
            streak: const Streak.initial(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('8 из 10'), findsOneWidget);
      expect(find.text('80% точность'), findsOneWidget);
      expect(find.text('Начать заново'), findsOneWidget);
      expect(find.text('Готово'), findsOneWidget);
    });

    testWidgets('a short round is scored out of its own length', (
      WidgetTester tester,
    ) async {
      final List<StudyCard> cards = List<StudyCard>.generate(
        4,
        _card,
      );
      await tester.pumpWidget(
        _wrap(
          RoundResultPanel(onDone: () {}),
          state: StudyRoundResult(
            round: Round(
              cards: cards,
              answers: <Answer>[
                for (int i = 0; i < 4; i++) _answer(cards[i], isCorrect: i < 3),
              ],
            ),
            progressByWordId: const <String, int>{},
            streak: const Streak.initial(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // «3 из 4», not «3 из 10».
      expect(find.text('3 из 4'), findsOneWidget);
      expect(find.text('75% точность'), findsOneWidget);
    });
  });

  group('RoundResultViewModel', () {
    test('ring fraction is the share of correct answers', () {
      final List<StudyCard> cards = List<StudyCard>.generate(
        Round.size,
        _card,
      );
      final RoundResultViewModel model = RoundResultViewModel.of(
        Round(
          cards: cards,
          answers: <Answer>[
            for (int i = 0; i < Round.size; i++)
              _answer(cards[i], isCorrect: i < 7),
          ],
        ),
      );

      expect(model.correct, 7);
      expect(model.total, Round.size);
      expect(model.accuracyPercent, 70);
      expect(model.ringFraction, closeTo(0.7, 0.001));
    });
  });
}
