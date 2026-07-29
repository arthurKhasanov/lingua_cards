import 'dart:math';

import 'package:injectable/injectable.dart';

/// The app's source of randomness.
///
/// Registered rather than constructed where it is needed: round assembly and
/// translation choice take a `Random` as a parameter, and that is the only reason
/// "half the cards are false" and "the order is shuffled" can be asserted in a
/// test at all. A `Random()` hidden inside a helper would make both untestable.
@module
abstract class RandomModule {
  @lazySingleton
  Random get random => Random();
}
