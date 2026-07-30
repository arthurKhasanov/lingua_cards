import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/app_bar/study_close_button.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/answer_alert.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/streak/streak_chip.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/study_content.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

/// A bloc whose state and side effects are pushed by the test.
class _DrivenStudyBloc extends Bloc<StudyEvent, StudyState>
    implements StudyBloc {
  _DrivenStudyBloc(super.initialState);

  final StreamController<StudySideEffect> _effects =
      StreamController<StudySideEffect>.broadcast();

  @override
  Stream<StudySideEffect> get effects => _effects.stream;

  void fire(StudySideEffect effect) => _effects.add(effect);

  void push(StudyState state) => emit(state);

  @override
  Future<void> close() async {
    await _effects.close();
    await super.close();
  }
}

const Word _word = Word(id: 'w-1', word: 'window', translation: 'окно');

StudyCard _card(int i) => StudyCard(
  word: Word(id: 'w-$i', word: 'window', translation: 'окно'),
  proposedTranslation: 'окно',
  isTranslationCorrect: true,
);

Round _round() => Round(cards: List<StudyCard>.generate(Round.size, _card));

StudyInProgress _inProgress(Streak streak) => StudyInProgress(
  round: _round(),
  progressByWordId: const <String, int>{},
  streak: streak,
);

Widget _app(_DrivenStudyBloc bloc, {Widget? body}) {
  return MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('ru'),
    home: BlocProvider<StudyBloc>.value(
      value: bloc,
      child: body ?? const StudyContent(),
    ),
  );
}

void main() {
  group('AnswerAlert placement', () {
    /// The narrowest iPhone the app supports, where the header is tightest.
    void useNarrowScreen(WidgetTester tester) {
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Future<Rect> showAlert(
      WidgetTester tester,
      _DrivenStudyBloc bloc, {
      required bool learned,
    }) async {
      bloc.fire(
        StudyAnswerFeedbackEffect(
          isCorrect: true,
          learnedWord: learned ? _word : null,
        ),
      );
      await tester.pump();
      // Past `alertIn`, so the plate is in its resting position rather than
      // mid-slide: a rect sampled during the slide would prove nothing.
      await tester.pump(AppDurations.alertIn.duration);
      return tester.getRect(find.byType(AnswerAlert));
    }

    testWidgets('is centred on the screen and clear of the close button', (
      WidgetTester tester,
    ) async {
      useNarrowScreen(tester);
      final _DrivenStudyBloc bloc = _DrivenStudyBloc(
        _inProgress(const Streak(current: 7, best: 12)),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(_app(bloc));
      await tester.pump();

      final Rect close = tester.getRect(find.byType(StudyCloseButton));
      final double screenCentre =
          tester.getSize(find.byType(MaterialApp)).width / 2;

      // Both variants: the emoji alone, and the wider «Слово выучено» one. As the
      // row's middle child the plate sat centred in the gap the chip and the
      // button left over — and that gap is not symmetric, so it hung right of
      // centre. It is now centred on the screen and padded away from the button.
      for (final bool learned in <bool>[false, true]) {
        final Rect alert = await showAlert(tester, bloc, learned: learned);

        expect(
          alert.center.dx,
          closeTo(screenCentre, 0.5),
          reason: 'plate is off centre (learned: \$learned)',
        );
        expect(
          alert.right,
          lessThanOrEqualTo(close.left),
          reason: 'plate reaches into the close button (learned: \$learned)',
        );

        await tester.pumpAndSettle();
      }
    });

    testWidgets('is level with the streak chip, not with the card', (
      WidgetTester tester,
    ) async {
      useNarrowScreen(tester);
      final _DrivenStudyBloc bloc = _DrivenStudyBloc(
        _inProgress(const Streak(current: 7, best: 12)),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(_app(bloc));
      await tester.pump();

      final Rect chip = tester.getRect(find.byType(StreakChip));
      final Rect alert = await showAlert(tester, bloc, learned: true);

      // The plate's centre sits in the chip's band — that is what "level with the
      // streak" means. Full containment is deliberately not asserted: widget tests
      // lay text out in a fixed-width test font, where «Слово выучено» is about
      // twice its real width and wraps to four lines, so the assertion would test
      // the test font rather than the layout.
      expect(alert.center.dy, greaterThanOrEqualTo(chip.top));
      expect(alert.center.dy, lessThanOrEqualTo(chip.bottom));

      await tester.pumpAndSettle();
    });
  });

  group('StreakChip record bump', () {
    /// Peak scale of the number, as a ratio to its resting width.
    ///
    /// Sampled from the transformed rect rather than the layout size: a
    /// `ScaleTransition` moves the paint transform and leaves the layout alone,
    /// so `getSize` would report 1.0 through the whole animation.
    Future<double> peakScale(
      WidgetTester tester, {
      required Streak from,
      required Streak to,
    }) async {
      final _DrivenStudyBloc bloc = _DrivenStudyBloc(_inProgress(from));
      addTearDown(bloc.close);

      await tester.pumpWidget(
        _app(
          bloc,
          body: const Scaffold(body: Align(child: StreakChip())),
        ),
      );
      await tester.pump();
      final double resting = tester.getRect(find.text('${from.current}')).width;

      bloc.push(_inProgress(to));
      // Twice: `emit` reaches `BlocSelector` through a broadcast stream, so the
      // rebuild lands on the frame after the one that delivered it.
      await tester.pump();
      await tester.pump();

      double peak = 1;
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        final double scale =
            tester.getRect(find.text('${to.current}')).width / resting;
        peak = scale > peak ? scale : peak;
      }
      await tester.pumpAndSettle();
      return peak;
    }

    testWidgets('a growth that sets the record jumps higher than an ordinary '
        'one', (WidgetTester tester) async {
      final double ordinary = await peakScale(
        tester,
        from: const Streak(current: 3, best: 9),
        to: const Streak(current: 4, best: 9),
      );
      final double record = await peakScale(
        tester,
        from: const Streak(current: 8, best: 8),
        to: const Streak(current: 9, best: 9),
      );

      // Both bump; the record bumps louder. The amplitudes are tokens, so this
      // asserts the relation and not the numbers.
      expect(ordinary, greaterThan(1.0));
      expect(record, greaterThan(ordinary));
      expect(
        AppDurations.streakRecordBumpScale,
        greaterThan(AppDurations.streakBumpScale),
      );
    });

    testWidgets('a reset does not bump at all', (WidgetTester tester) async {
      final _DrivenStudyBloc bloc = _DrivenStudyBloc(
        _inProgress(const Streak(current: 5, best: 9)),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        _app(
          bloc,
          body: const Scaffold(body: Align(child: StreakChip())),
        ),
      );
      await tester.pump();

      bloc.push(_inProgress(const Streak(current: 0, best: 9)));
      await tester.pump();
      await tester.pump();

      final double resting = tester.getRect(find.text('0')).width;
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        // A bump on zero would read as praise for getting it wrong.
        expect(tester.getRect(find.text('0')).width, closeTo(resting, 0.01));
      }
    });
  });
}
