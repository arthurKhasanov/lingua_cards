import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/router/app_router.gr.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';

/// Two routes, no tabs: home and study (`architecture.md` §9).
@AutoRouterConfig()
@lazySingleton
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: HomeRoute.page, initial: true),
    CustomRoute<void>(
      page: StudyRoute.page,
      // Tap = lift = transition, one movement instead of "animate, then
      // navigate". The study screen slides up from below while the deck's Hero
      // continues into the round card; the gradient does not move at all,
      // because it lives in AppShell above the router — which is what makes the
      // two screens read as one surface (`screens.md` §1.2).
      transitionsBuilder: _liftTransition,
      duration: AppDurations.deckLift.duration,
      reverseDuration: AppDurations.deckLift.duration,
      // Opaque, so home stops being painted once the transition ends. With
      // `opaque: false` its numbers and deck showed through the study screen —
      // the gradient still comes from AppShell above the router, and the Scaffold
      // stays transparent, so the two screens share a background without sharing
      // a frame.
    ),
  ];

  static Widget _liftTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Reduced motion: a crossfade instead of the lift (`design_tokens.md` §6).
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: AppDurations.deckLiftReduced.curve,
        ),
        child: child,
      );
    }

    final Animation<double> curved = CurvedAnimation(
      parent: animation,
      curve: AppDurations.deckLift.curve,
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    );
  }
}
