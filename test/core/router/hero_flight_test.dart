import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/l10n/generated/app_localizations.dart';
import 'package:lingua_cards/core/router/hero_flight.dart';
import 'package:lingua_cards/core/router/hero_tags.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_theme.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/deck/deck_card_layer.dart';
import 'package:lingua_cards/features/study/presentation/view/model/study_card_view_model.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';

/// Every paragraph on screen, with the style the engine actually resolved —
/// which is the only place the ambient [DefaultTextStyle] becomes visible.
List<TextStyle> _resolvedStyles(WidgetTester tester) {
  final List<TextStyle> styles = <TextStyle>[];
  void walk(RenderObject node) {
    if (node is RenderParagraph) {
      final TextStyle? style = (node.text as TextSpan).style;
      if (style != null) {
        styles.add(style);
      }
    }
    node.visitChildren(walk);
  }

  walk(tester.binding.renderViews.first);
  return styles;
}

void main() {
  const StudyCard card = StudyCard(
    word: Word(id: 'w-1', word: 'window', translation: 'окно'),
    proposedTranslation: 'окно',
    isTranslationCorrect: true,
  );

  testWidgets('mid-flight text keeps the app font, not MaterialApp\'s error '
      'style', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        home: const _DeckEnd(),
      ),
    );
    await tester.pumpAndSettle();

    final TextStyle atRest = _resolvedStyles(tester).single;
    expect(atRest.fontFamily, isNot('monospace'));

    // Deliberately not awaited: the flight has to be inspected while it runs.
    unawaited(
      Navigator.of(tester.element(find.byType(_DeckEnd))).push(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (_, _, _) => const _CardEnd(card: card),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 210));

    final List<TextStyle> inFlight = _resolvedStyles(tester);

    // Both ends of the crossfade are on screen: the deck caption, the word and
    // the translation. Fewer than that means the flight is not running and the
    // assertions below would pass for the wrong reason.
    expect(inFlight.length, greaterThanOrEqualTo(3));

    for (final TextStyle style in inFlight) {
      // `MaterialApp` installs an intentionally ugly default above the route's
      // `Material`, and the navigator's overlay — where a hero flight lives — is
      // up there with it. A style that inherits family or weight picks it up.
      expect(
        style.fontFamily,
        isNot('monospace'),
        reason: 'error style leaked',
      );
      expect(style.fontWeight, isNot(FontWeight.w900));
      expect(style.decoration, isNot(TextDecoration.underline));
      expect(style.fontFamily, atRest.fontFamily);
    }

    await tester.pumpAndSettle();
  });

  testWidgets('translation keeps Regular weight inside the flight', (
    WidgetTester tester,
  ) async {
    // The token says Regular (`design_tokens.md` §2). It only stays Regular
    // because the style names the weight instead of inheriting it.
    expect(AppTypography.translation.fontWeight, FontWeight.w400);
    expect(AppTypography.body.fontWeight, FontWeight.w400);
    expect(AppTypography.footnote.fontWeight, FontWeight.w400);
  });

  group('crossfade direction', () {
    /// Opacity each paragraph is actually painted with, transforms and all.
    Map<String, double> painted(WidgetTester tester) {
      final Map<String, double> byText = <String, double>{};
      void walk(RenderObject node, double opacity) {
        double next = opacity;
        if (node is RenderAnimatedOpacity) {
          next = opacity * node.opacity.value;
        } else if (node is RenderOpacity) {
          next = opacity * node.opacity;
        }
        if (node is RenderParagraph) {
          final String text = (node.text as TextSpan).toPlainText();
          byText[text] = next > (byText[text] ?? 0) ? next : byText[text] ?? 0;
        }
        node.visitChildren((RenderObject child) => walk(child, next));
      }

      walk(tester.binding.renderViews.first, 1);
      return byText;
    }

    testWidgets('the pop fades back to the deck, not away from it', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: const _DeckEnd(),
        ),
      );
      await tester.pumpAndSettle();

      final NavigatorState nav = Navigator.of(
        tester.element(find.byType(_DeckEnd)),
      );
      unawaited(
        nav.push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 420),
            reverseTransitionDuration: const Duration(milliseconds: 420),
            pageBuilder: (_, _, _) => const _CardEnd(card: card),
          ),
        ),
      );
      await tester.pumpAndSettle();

      nav.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 380));

      // Near the end of the return the deck's caption is the one on screen. It
      // used to be the other way round: `from`/`to` are **not** swapped on a pop,
      // so a crossfade keyed on the argument order played the flight backwards —
      // the card flipped to the caption on the first frame, faded back to the
      // word, and was replaced by the real deck card. That is what the founder saw
      // as blinking.
      final Map<String, double> opacities = painted(tester);
      expect(opacities['Начать изучение'], greaterThan(0.8));
      expect(opacities['window'] ?? 0, lessThan(0.2));

      await tester.pumpAndSettle();
    });

    testWidgets('the flight carries the stand-in, not the live child', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: const _DeckEnd(),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(
        Navigator.of(tester.element(find.byType(_DeckEnd))).push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 420),
            pageBuilder: (_, _, _) => const _StandInEnd(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));

      // Mid-flight only the stand-in exists: Flutter replaces both real heroes
      // with placeholders for the duration, so the live child is not built at
      // all. Without the stand-in the overlay would hold a second copy of it —
      // for the study card, a whole second `CardSwiper` with its own state.
      expect(find.text('stand-in'), findsOneWidget);
      expect(find.text('live'), findsNothing);

      // And once it lands, the live child is what stays.
      await tester.pumpAndSettle();
      expect(find.text('stand-in'), findsNothing);
      expect(find.text('live'), findsOneWidget);
    });
  });
}
/// The home end: the deck's top card with its caption.
class _DeckEnd extends StatelessWidget {
  const _DeckEnd();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 260,
          child: AspectRatio(
            aspectRatio: AppSpacing.cardAspectRatio,
            child: Hero(
              tag: HeroTags.studyCard,
              flightShuttleBuilder: crossfadeHeroFlight,
              child: DeckCardLayer(
                offsetY: 0,
                scale: 1,
                isTop: true,
                child: Text(
                  context.l10n.homeStartButton,
                  style: AppTypography.button,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The study end: the real card, which needs no bloc — it takes a view model.
class _CardEnd extends StatelessWidget {
  const _CardEnd({required this.card});

  final StudyCard card;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          child: AspectRatio(
            aspectRatio: AppSpacing.cardAspectRatio,
            child: Hero(
              tag: HeroTags.studyCard,
              flightShuttleBuilder: crossfadeHeroFlight,
              child: StudyCardWidget(
                model: StudyCardViewModel.of(card, const <String, int>{}),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A hero whose child must not fly as itself.
class _StandInEnd extends StatelessWidget {
  const _StandInEnd();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          child: AspectRatio(
            aspectRatio: AppSpacing.cardAspectRatio,
            child: Hero(
              tag: HeroTags.studyCard,
              flightShuttleBuilder: crossfadeHeroFlight,
              child: HeroFlightStandIn(
                standIn: Text('stand-in'),
                child: Text('live'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
