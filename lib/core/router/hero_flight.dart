import 'package:flutter/material.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';

/// Marks a hero child that must not fly as itself.
///
/// A hero's child is rebuilt inside the navigator's overlay for the duration of
/// the flight, so anything interactive flies as a **second live copy**: the study
/// card used to put a whole `CardSwiper` up there, with its own state, its own
/// cards and a post-frame callback writing into the screen's drag notifier. None
/// of that is visible during a 420 ms crossfade, and all of it is built at the
/// exact moment the transition needs the frame budget.
///
/// [standIn] is what the flight carries instead: the same picture, none of the
/// machinery. Outside a flight this widget is its [child] and nothing else.
class HeroFlightStandIn extends StatelessWidget {
  const HeroFlightStandIn({
    required this.standIn,
    required this.child,
    super.key,
  });

  /// Painted during the flight in place of [child].
  final Widget standIn;

  final Widget child;

  /// The widget a shuttle should carry for [hero]'s child.
  static Widget of(Hero hero) {
    final Widget child = hero.child;
    return child is HeroFlightStandIn ? child.standIn : child;
  }

  @override
  Widget build(BuildContext context) => child;
}

/// What the card looks like mid-flight between the two screens.
///
/// The default shuttle carries the **destination** hero for the whole flight, so
/// the caption on the deck's top card was replaced by the round's word the instant
/// the finger left the screen — the flight then read as "a different card moved",
/// which is exactly the seam the lift is supposed to hide. Crossfading the two
/// heroes' own children over the flight makes one card become the other.
///
/// Lives in `core/router` next to the tag, and for the same reason: both features
/// hold an end of this transition and neither may import the other's
/// `presentation` (`architecture.md` §2).
///
/// The children must not depend on a bloc: the shuttle is built inside the
/// navigator's overlay, above every `BlocProvider` a route puts in the tree.
/// [HeroFlightStandIn] is how an end of the flight says what to carry instead of
/// itself.
///
/// For the same reason the shuttle carries a [DefaultTextStyle] of its own. The
/// overlay hangs **above** the route's `Material`, and the only ambient default
/// left up there is the one `MaterialApp` installs to shame you for unstyled
/// text: `monospace`, `w900`, red, double yellow underline. Our styles set size
/// and colour but inherit family and — where the token says Regular — weight, so
/// mid-flight the word arrived monospace and underlined in yellow, then snapped
/// back the instant the flight ended. Taking the style from `toHeroContext`,
/// which is inside the destination route's `Material`, is what the parameter is
/// for.

Widget crossfadeHeroFlight(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection flightDirection,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) {
  final Widget from = HeroFlightStandIn.of(fromHeroContext.widget as Hero);
  final Widget to = HeroFlightStandIn.of(toHeroContext.widget as Hero);

  // **The two contexts do not swap on a pop.** `animation` still runs 0 → 1, and
  // `toHeroContext` is still the hero the flight started from — so a crossfade
  // written as "from fades out, to fades in" plays the return backwards: measured
  // on 2026-07-30, the card flipped to the deck's caption on the first frame and
  // then faded back to the round's word, landing on the word just as the real
  // home card replaced it. That is the blinking the founder saw.
  //
  // `flightDirection` is the only thing that says which end is which, so it, and
  // not the argument order, decides who fades in.
  final bool isPop = flightDirection == HeroFlightDirection.pop;
  final Widget arriving = isPop ? from : to;
  final Widget leaving = isPop ? to : from;

  final Animation<double> curved = CurvedAnimation(
    parent: animation,
    curve: AppDurations.deckLift.curve,
  );

  return DefaultTextStyle(
    style: DefaultTextStyle.of(toHeroContext).style,
    child: Stack(
      fit: StackFit.expand,
      children: <Widget>[
        FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0).animate(curved),
          child: leaving,
        ),
        FadeTransition(opacity: curved, child: arriving),
      ],
    ),
  );
}
