import 'package:lingua_cards/core/error/failure.dart';

/// What can go wrong inside this module, as far as a screen is concerned.
///
/// Three branches, one per decision a caller can actually make: hide the start
/// button, seed again, or degrade to an empty state. A branch per call site would
/// give the bloc a `switch` it has no answer for.
sealed class VocabularyFailure extends Failure {
  const VocabularyFailure({super.cause});
}

/// Every word is in the learned pool. Not an error condition — the good ending;
/// home shows «Все 50 слов выучены» and disables the deck.
final class NothingLeftToLearnFailure extends VocabularyFailure {
  const NothingLeftToLearnFailure();
}

/// The asset is missing, empty or not the shape we expect. Fatal to the round:
/// with no words there is nothing to build a card from.
final class EmptyDictionaryFailure extends VocabularyFailure {
  const EmptyDictionaryFailure({super.cause});
}

/// A Hive box could not be read or written. Never shown to the user: pools
/// degrade to empty, the record to zero, and the session continues.
final class VocabularyStorageFailure extends VocabularyFailure {
  const VocabularyStorageFailure({super.cause});
}
