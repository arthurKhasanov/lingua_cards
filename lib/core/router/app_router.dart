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
    CustomRoute<void>(
      page: HomeRoute.page,
      initial: true,
      // Home is a custom route only so it can react to what is pushed on top of
      // it: it recedes while study arrives. Without that the screen the card flew
      // out of just vanished, and a card flying away from a frozen screen is two
      // events rather than one.
      transitionsBuilder: _homeRecedeTransition,
      duration: AppDurations.deckLift.duration,
      reverseDuration: AppDurations.deckLift.duration,
    ),
    CustomRoute<void>(
      page: StudyRoute.page,
      // Tap = lift = transition, one movement instead of "animate, then
      // navigate". The deck's Hero carries the card into the round while the rest
      // of the study screen fades up around it; the gradient does not move at all,
      // because it lives in AppShell above the router — which is what makes the
      // two screens read as one surface (`screens.md` §1.2).
      //
      // Revision 2026-07-30: a fade, not a slide up. The screen sliding while the
      // card flew gave two directions of travel at once, and the card — the thing
      // the eye follows — lost the race against a whole moving screen.
      transitionsBuilder: _studyRevealTransition,
      duration: AppDurations.deckLift.duration,
      reverseDuration: AppDurations.deckLift.duration,
      // Opaque, so home stops being painted once the transition ends. With
      // `opaque: false` its numbers and deck showed through the study screen —
      // the gradient still comes from AppShell above the router, and the Scaffold
      // stays transparent, so the two screens share a background without sharing
      // a frame.
    ),
  ];

  /// Study arriving: everything except the flying card fades up in place.
  static Widget _studyRevealTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Reduced motion: the same crossfade, just shorter (`design_tokens.md` §6).
    final Curve curve = MediaQuery.disableAnimationsOf(context)
        ? AppDurations.deckLiftReduced.curve
        : AppDurations.deckLift.curve;

    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: curve),
      child: child,
    );
  }

  /// Home stepping back as study is pushed over it.
  ///
  /// Driven by [secondaryAnimation] — the animation of the route that covered this
  /// one, not of this route's own arrival.
  static Widget _homeRecedeTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    final Animation<double> curved = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppDurations.deckLift.curve,
    );

    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0).animate(curved),
      child: ScaleTransition(
        // A small step back, not a zoom: the deck's own card is flying out of this
        // screen, and the screen has to yield to it without competing.
        scale: Tween<double>(
          begin: 1,
          end: AppDurations.screenRecedeScale,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
