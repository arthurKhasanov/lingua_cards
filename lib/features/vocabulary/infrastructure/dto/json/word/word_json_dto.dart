import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_languages/word_languages.dart';

/// One entry of `assets/data/words.json`: a concept and its label in every
/// language the file carries.
///
/// The entry has no «word» and no «translation» — which of the labels is which
/// depends on [WordLanguages] and is decided in [toEntity]. That is what makes
/// adding a language a data change: one more key in [terms], no code touched.
///
/// Never leaves `infrastructure`: the mapping into a domain entity happens here,
/// so a change to the JSON shape stops at this file.
final class WordJsonDto {
  const WordJsonDto({required this.id, required this.terms});

  /// Throws [FormatException] on anything that is not the expected shape. The
  /// repository above catches it at the boundary and turns it into a `Failure` —
  /// exceptions do not travel further than this layer.
  factory WordJsonDto.fromJson(Map<String, dynamic> json) {
    final Object? id = json['id'];
    final Object? terms = json['terms'];

    if (id is! String || id.isEmpty) {
      throw FormatException('word entry has no id: $json');
    }
    if (terms is! Map<String, dynamic> || terms.isEmpty) {
      throw FormatException('word entry $id has no terms map: $json');
    }

    final Map<String, String> labels = <String, String>{};
    for (final MapEntry<String, dynamic> term in terms.entries) {
      final Object? label = term.value;
      if (label is! String || label.isEmpty) {
        throw FormatException('word $id has an empty ${term.key} label');
      }
      labels[term.key] = label;
    }

    return WordJsonDto(id: id, terms: Map<String, String>.unmodifiable(labels));
  }

  /// UUID v4 from the asset. Taken as given, never generated here: pools and
  /// progress are keyed by it, so a fresh id would orphan a word's progress.
  final String id;

  /// Label per language code: `{ "en": "window", "ru": "окно" }`.
  final Map<String, String> terms;

  bool covers(Iterable<String> languages) => languages.every(terms.containsKey);

  /// The word as the user will see it in [languages].
  ///
  /// Throws [FormatException] when a label is missing — the caller is expected
  /// to have resolved [languages] against the languages the file declares, so a
  /// gap here means the entry itself is incomplete.
  Word toEntity(WordLanguages languages) {
    final String? term = terms[languages.term];
    final String? translation = terms[languages.translation];

    if (term == null || translation == null) {
      throw FormatException('word $id does not cover $languages');
    }

    return Word(id: id, word: term, translation: translation);
  }
}
