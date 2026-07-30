import 'dart:ui';

import 'package:injectable/injectable.dart';

/// The window the app is drawn into, and — the reason it is registered — the
/// system locale.
///
/// Same motive as `AssetModule`: a repository that reaches for
/// `PlatformDispatcher.instance` cannot be told it is running on a Spanish
/// phone, so the rule "the interface language comes from the system" would only
/// be checkable by hand.
@module
abstract class PlatformModule {
  @lazySingleton
  PlatformDispatcher get platformDispatcher => PlatformDispatcher.instance;
}
