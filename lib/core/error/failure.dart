import 'package:equatable/equatable.dart';

/// Everything that can go wrong in an app with no network.
///
/// Three branches here, not a hierarchy per call site: `core` reads an asset and
/// a local box, and nothing else. A branch is added when a new *source* of
/// failure appears, not when a new call site does.
///
/// `base`, not `sealed`: a feature adds its own domain failures by extending this
/// (see `VocabularyFailure`), and `sealed` would forbid that outside this library.
/// Nothing needs an exhaustive `switch` over *every* failure in the app — the
/// exhaustive switches that matter are per feature, over that feature's own
/// sealed subtree. `base` still blocks `implements`, so every failure keeps this
/// class's `cause` and equality.
abstract base class Failure extends Equatable {
  const Failure({this.cause});

  /// Original exception, kept for logs only. Never shown to the user:
  /// storage errors degrade silently (`product_spec.md` §9).
  final Object? cause;

  @override
  List<Object?> get props => [cause];
}

/// Hive box could not be opened, read or written.
final class StorageFailure extends Failure {
  const StorageFailure({super.cause});
}

/// Bundled asset is missing or is not the JSON we expect.
final class AssetFailure extends Failure {
  const AssetFailure({super.cause});
}

/// Anything the layers below failed to classify.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({super.cause});
}
