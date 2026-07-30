import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/widget/app_emoji.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/alert_emoji.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/answer_alert.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/streak/streak_chip.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/study_content.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

/// A bloc whose state and effects the test drives directly.
class _DrivenStudyBloc extends Bloc<StudyEvent, StudyState>
    implements StudyBloc {
  _DrivenStudyBloc(super.initialState);

  final StreamController<StudySideEffect> _effects =
      StreamController<StudySideEffect>.broadcast();

  @override
  Stream<StudySideEffect> get effects => _effects.stream;

  void push(StudySideEffect effect) => _effects.add(effect);

  void setState(StudyState state) => emit(state);

  @override
  Future<void> close() async {
    await _effects.close();
    return super.close();
  }
}

StudyCard _card(int i) {
  return StudyCard(
    word: Word(id: 'w-$i', word: 'window', translation: 'окно'),
    proposedTranslation: 'окно',
    isTranslationCorrect: true,
  );
}

StudyState _inProgress({Streak streak = const Streak.initial()}) {
  return StudyInProgress(
    round: Round(cards: List<StudyCard>.generate(Round.size, _card)),
    progressByWordId: const <String, int>{},
    streak: streak,
  );
}

Future<_DrivenStudyBloc> _pumpScreen(
  WidgetTester tester,
  StudyState state,
) async {
  final _DrivenStudyBloc bloc = _DrivenStudyBloc(state);
  tester.view.physicalSize = const Size(750, 1334);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: BlocProvider<StudyBloc>.value(
        value: bloc,
        child: const StudyContent(),
      ),
    ),
  );
  await tester.pump();
  return bloc;
}

void main() {
  group('answer feedback reaches the screen', () {
    testWidgets('a correct answer raises a plate with an approving emoji', (
      WidgetTester tester,
    ) async {
      final _DrivenStudyBloc bloc = await _pumpScreen(tester, _inProgress());

      expect(find.byType(AnswerAlert), findsNothing);

      bloc.push(const StudyAnswerFeedbackEffect(isCorrect: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Without this the user has no way of telling whether the answer was right:
      // the overlay only reports the direction of their own judgement.
      expect(find.byType(AnswerAlert), findsOneWidget);
      final Text emoji = tester.widget<Text>(
        find
            .descendant(
              of: find.byType(AnswerAlert),
              matching: find.byType(Text),
            )
            .first,
      );
      expect(AlertEmoji.correct, contains(emoji.data));

      await bloc.close();
    });

    testWidgets('a wrong answer raises a plate with a surprised emoji', (
      WidgetTester tester,
    ) async {
      final _DrivenStudyBloc bloc = await _pumpScreen(tester, _inProgress());

      bloc.push(const StudyAnswerFeedbackEffect(isCorrect: false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final Text emoji = tester.widget<Text>(
        find
            .descendant(
              of: find.byType(AnswerAlert),
              matching: find.byType(Text),
            )
            .first,
      );
      // Surprise, not reproach — and never 👍/👎, which mean a judgement about the
      // translation (rule 7).
      expect(AlertEmoji.wrong, contains(emoji.data));
      expect(AlertEmoji.wrong, isNot(contains('👎')));

      await bloc.close();
    });

    testWidgets('a learned word adds the label to the same plate', (
      WidgetTester tester,
    ) async {
      final _DrivenStudyBloc bloc = await _pumpScreen(tester, _inProgress());

      bloc.push(
        const StudyAnswerFeedbackEffect(
          isCorrect: true,
          learnedWord: Word(
            id: 'w-0',
            word: 'window',
            translation: 'окно',
          ),
          withConfetti: true,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // One plate, enriched — not two overlapping ones (rule 8).
      expect(find.byType(AnswerAlert), findsOneWidget);
      expect(find.text('Слово выучено'), findsOneWidget);

      await bloc.close();
    });

    testWidgets('the plate goes away on its own', (WidgetTester tester) async {
      final _DrivenStudyBloc bloc = await _pumpScreen(tester, _inProgress());

      bloc.push(const StudyAnswerFeedbackEffect(isCorrect: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AnswerAlert), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(AnswerAlert), findsNothing);

      await bloc.close();
    });
  });

  group('streak on screen', () {
    testWidgets('the chip shows the streak and follows it up', (
      WidgetTester tester,
    ) async {
      final _DrivenStudyBloc bloc = await _pumpScreen(
        tester,
        _inProgress(streak: const Streak(current: 6, best: 8)),
      );

      expect(find.text('6'), findsOneWidget);
      expect(find.text('рекорд 8'), findsOneWidget);
      // The flame is a real glyph now that cupertino_icons is in the pubspec;
      // without the font it rendered as a box with a question mark.
      expect(find.text(AppEmoji.flame), findsOneWidget);

      bloc.setState(_inProgress(streak: const Streak(current: 7, best: 8)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('7'), findsOneWidget);

      await bloc.close();
    });

    testWidgets('a reset shows zero', (WidgetTester tester) async {
      final _DrivenStudyBloc bloc = await _pumpScreen(
        tester,
        _inProgress(streak: const Streak(current: 4, best: 9)),
      );

      bloc.setState(_inProgress(streak: const Streak(current: 0, best: 9)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('0'), findsOneWidget);
      // The record survives the reset — that is why there are two numbers.
      expect(find.text('рекорд 9'), findsOneWidget);

      await bloc.close();
    });
  });

  group('StreakChip in isolation', () {
    testWidgets('renders the flame, the label and both numbers', (
      WidgetTester tester,
    ) async {
      final _DrivenStudyBloc bloc = _DrivenStudyBloc(
        _inProgress(streak: const Streak(current: 3, best: 5)),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: BlocProvider<StudyBloc>.value(
            value: bloc,
            child: const Scaffold(body: Center(child: StreakChip())),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Стрик'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('рекорд 5'), findsOneWidget);

      await bloc.close();
    });
  });
}
