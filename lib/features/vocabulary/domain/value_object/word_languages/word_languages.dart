import 'package:equatable/equatable.dart';

/// Which two languages a [Word] is built from: the one being studied and the
/// one it is read in.
///
/// The dictionary itself is symmetric — an entry is a concept with a label per
/// language — so «English word, Russian translation» is not a property of the
/// data but a pair of choices made at load time. Studying Russian from an
/// English interface is the same asset read with the two codes swapped.
///
/// [term] comes from the user (a setting, once there is a screen for it),
/// [translation] from the system locale. They are never equal: a card showing
/// «window / window» is not a question.
final class WordLanguages extends Equatable {
  const WordLanguages({required this.term, required this.translation});

  /// Language of the word on the front of the card — the one being learned.
  /// BCP 47 primary subtag, lowercase: `en`, `ru`, `es`.
  final String term;

  /// Language of the proposed translation — the one the user already reads.
  final String translation;

  @override
  List<Object?> get props => [term, translation];

  @override
  String toString() => 'WordLanguages($term → $translation)';
}
