import 'package:equatable/equatable.dart';

/// A dictionary fact: one English spelling and its single correct translation.
///
/// A word knows nothing about which translation was proposed to the user — that
/// is a card's business. Keeping the two apart is what lets the same word appear
/// with a true translation in one round and a false one in the next.
final class Word extends Equatable {
  const Word({required this.id, required this.word, required this.translation});

  /// UUID v4 from the asset.
  ///
  /// **Never regenerated.** Pools and progress store ids; a new UUID means a new
  /// word with zero progress and an orphaned old record (`content.md`).
  final String id;

  final String word;

  /// The one correct translation. The dataset has no duplicate translations, and
  /// that is what makes a false translation borrowed from another word always
  /// distinguishable from this one.
  final String translation;

  @override
  List<Object?> get props => [id, word, translation];
}
