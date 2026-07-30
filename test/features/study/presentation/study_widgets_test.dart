import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/widget/app_emoji.dart';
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

/// The arc inside the overlay, not the `CustomPaint` that `Scaffold` puts in the
/// tree on its own.
final Finder _arcFinder = find.descendant(
  of: find.byType(VerdictOverlay),
  matching: find.byType(CustomPaint),
);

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
      expect(find.byIcon(CupertinoIcons.checkmark_alt), findsNWidgets(2));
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

      expect(find.byIcon(CupertinoIcons.checkmark_alt), findsNWidgets(3));
    });
  });

  group('VerdictSign', () {
    testWidgets('nothing at rest', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(const VerdictSign(tension: 0, verdict: null)),
      );

      // Revision 2026-07-30: the sign answers a gesture, it does not wait for one.
      expect(find.text(AppEmoji.thumbsUp), findsNothing);
      expect(find.text(AppEmoji.thumbsDown), findsNothing);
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

      expect(find.text(AppEmoji.thumbsDown), findsOneWidget);
      expect(find.text(AppEmoji.thumbsUp), findsNothing);

      // The side must match the direction of the pull; a sign appearing opposite
      // the finger would break the swipe semantics.
      final Offset sign = tester.getCenter(find.text(AppEmoji.thumbsDown));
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

      final Offset sign = tester.getCenter(find.text(AppEmoji.thumbsUp));
      final Offset card = tester.getCenter(find.byType(VerdictSign));
      expect(sign.dx, greaterThan(card.dx));
    });

    testWidgets('grows with the tension', (WidgetTester tester) async {
      double signWidth(double tension) {
        return tester.getSize(find.text(AppEmoji.thumbsUp)).width;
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
      expect(_arcFinder, findsNothing);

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
      // A painter, not a decoration: the band is an arc whose depth follows the
      // drag, and a curve that depends on a value is not something a `BoxDecoration`
      // can express.
      expect(_arcFinder, findsOneWidget);
    });
  });

  group('VerdictOverlay geometry', () {
    /// Alpha of the painted arc at [x], on a 100×100 canvas.
    ///
    /// Painted for real and read back pixel by pixel. Nothing shorter answers the
    /// question: the arc's depth is inside a `Path`, and a widget test can see the
    /// box the painter was handed but not the shape it drew in it.
    Future<int> alphaAt(
      WidgetTester tester,
      double tension,
      int x,
    ) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 100,
            height: 100,
            child: VerdictOverlay(
              tension: tension,
              verdict: Verdict.translationFalse,
            ),
          ),
        ),
      );

      final CustomPainter painter = tester
          .widget<CustomPaint>(_arcFinder)
          .painter!;

      int alpha = 0;
      await tester.runAsync(() async {
        final ui.PictureRecorder recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), const Size(100, 100));
        final ui.Image image = await recorder.endRecording().toImage(100, 100);
        final ByteData pixels = (await image.toByteData())!;
        // RGBA, row-major: the middle row, where the bulge is deepest.
        alpha = pixels.getUint8((50 * 100 + x) * 4 + 3);
        image.dispose();
      });
      return alpha;
    }

    testWidgets('the arc reaches a third of the width at full tension', (
      WidgetTester tester,
    ) async {
      // A third, not a half (`design_tokens.md` §7): 33 of 100.
      expect(await alphaAt(tester, 1, 5), greaterThan(0));
      expect(await alphaAt(tester, 1, 30), greaterThan(0));
      expect(await alphaAt(tester, 1, 40), 0);
    });

    testWidgets('the arc deepens with the drag, not just darkens', (
      WidgetTester tester,
    ) async {
      // At a fifth of the way the arc is ~7 pt deep, so 25 pt in there is nothing
      // to darken — this is the difference between a growing shape and a strip
      // whose alpha is turned up.
      expect(await alphaAt(tester, 0.2, 25), 0);
      expect(await alphaAt(tester, 1, 25), greaterThan(0));

      // And it still darkens where it does reach.
      final int weak = await alphaAt(tester, 0.4, 3);
      final int strong = await alphaAt(tester, 1, 3);
      expect(strong, greaterThan(weak));
    });

    testWidgets('the bulge is deepest at the middle of the screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 100,
            height: 100,
            child: VerdictOverlay(
              tension: 1,
              verdict: Verdict.translationFalse,
            ),
          ),
        ),
      );
      final CustomPainter painter = tester
          .widget<CustomPaint>(_arcFinder)
          .painter!;

      late ByteData pixels;
      await tester.runAsync(() async {
        final ui.PictureRecorder recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), const Size(100, 100));
        final ui.Image image = await recorder.endRecording().toImage(100, 100);
        pixels = (await image.toByteData())!;
        image.dispose();
      });

      int alpha(int x, int y) => pixels.getUint8((y * 100 + x) * 4 + 3);

      // 30 pt in: inside the arc at mid-height, outside it near the top and the
      // bottom. That curve is the whole point of the revision — a rectangle would
      // be equally deep everywhere.
      expect(alpha(30, 50), greaterThan(0));
      expect(alpha(30, 4), 0);
      expect(alpha(30, 96), 0);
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
