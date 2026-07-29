import 'package:equatable/equatable.dart';

/// Everything that can go wrong in an app with no network.
///
/// Three branches, not a hierarchy per call site: the app reads an asset and a
/// local box, and nothing else. A branch is added when a new *source* of
/// failure appears, not when a new call site does.
sealed class Failure extends Equatable {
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
