import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Where bundled assets are read from.
///
/// Registered instead of reaching for the `rootBundle` global inside a repository:
/// a test then hands over its own bundle through the constructor, and the
/// repository has no opinion about which one it got. Without this registration
/// `injectable` has nothing to inject and the container throws at startup —
/// which is exactly how this module came to exist.
@module
abstract class AssetModule {
  @lazySingleton
  AssetBundle get assetBundle => rootBundle;
}
