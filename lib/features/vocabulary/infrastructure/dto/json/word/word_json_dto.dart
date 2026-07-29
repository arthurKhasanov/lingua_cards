import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';

/// The only place that knows the shape of `assets/data/words.json`.
///
/// Never leaves `infrastructure`: the mapping into a domain entity happens here,
/// in [toEntity], so a change to the JSON shape stops at this file.
final class WordJsonDto {
  const WordJsonDto({
    required this.id,
    required this.word,
    required this.translation,
  });

  /// Throws [FormatException] on anything that is not the expected shape. The
  /// repository above catches it at the boundary and turns it into a `Failure` —
  /// exceptions do not travel further than this layer.
  factory WordJsonDto.fromJson(Map<String, dynamic> json) {
    final Object? id = json['id'];
    final Object? word = json['word'];
    final Object? translation = json['translation'];

    if (id is! String || word is! String || translation is! String) {
      throw FormatException('word entry is not {id, word, translation}: $json');
    }
    if (id.isEmpty || word.isEmpty || translation.isEmpty) {
      throw FormatException('word entry has an empty field: $json');
    }

    return WordJsonDto(id: id, word: word, translation: translation);
  }

  /// UUID v4 from the asset. Taken as given, never generated here: pools and
  /// progress are keyed by it, so a fresh id would orphan a word's progress.
  final String id;
  final String word;
  final String translation;

  Word toEntity() => Word(id: id, word: word, translation: translation);
}
