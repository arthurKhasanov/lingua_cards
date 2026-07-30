import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_languages/word_languages.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/dto/json/word/word_json_dto.dart';

/// `assets/data/words.json` as a whole: a header declaring which languages the
/// file carries, plus the entries.
///
/// The header exists so that a missing translation is caught when the file is
/// read, not when a card is built: every entry must cover every declared
/// language. Adding a language is then a two-step data change that fails loudly
/// if only the first step is done — declare it in `languages`, fill it into all
/// fifty `terms`.
final class DictionaryJsonDto {
  const DictionaryJsonDto({
    required this.schemaVersion,
    required this.languages,
    required this.defaultTermLanguage,
    required this.defaultTranslationLanguage,
    required this.entries,
  });

  /// Throws [FormatException] on anything that is not the expected shape.
  factory DictionaryJsonDto.fromJson(Map<String, dynamic> json) {
    final Object? version = json['schemaVersion'];
    final Object? languages = json['languages'];
    final Object? defaultTerm = json['defaultTermLanguage'];
    final Object? defaultTranslation = json['defaultTranslationLanguage'];
    final Object? entries = json['entries'];

    if (version != supportedSchemaVersion) {
      throw FormatException('words.json schemaVersion is not 2: $version');
    }
    if (languages is! List || languages.isEmpty) {
      throw const FormatException('words.json declares no languages');
    }
    if (entries is! List || entries.isEmpty) {
      throw const FormatException('words.json has no entries');
    }

    final List<String> codes = languages
        .map(
          (Object? code) => code is String && code.isNotEmpty
              ? code
              : throw FormatException('not a language code: $code'),
        )
        .toList(growable: false);

    if (!codes.contains(defaultTerm) || !codes.contains(defaultTranslation)) {
      throw FormatException(
        'default languages are not among $codes: '
        '$defaultTerm, $defaultTranslation',
      );
    }
    if (defaultTerm == defaultTranslation) {
      throw FormatException('default languages coincide: $defaultTerm');
    }

    final List<WordJsonDto> words = entries
        .map(
          (Object? entry) => entry is Map<String, dynamic>
              ? WordJsonDto.fromJson(entry)
              : throw FormatException('word entry is not an object: $entry'),
        )
        .toList(growable: false);

    for (final WordJsonDto word in words) {
      if (!word.covers(codes)) {
        throw FormatException('word ${word.id} does not cover all of $codes');
      }
    }

    return DictionaryJsonDto(
      schemaVersion: supportedSchemaVersion,
      languages: List<String>.unmodifiable(codes),
      defaultTermLanguage: defaultTerm! as String,
      defaultTranslationLanguage: defaultTranslation! as String,
      entries: List<WordJsonDto>.unmodifiable(words),
    );
  }

  /// Bumped when the shape changes in a way the parser cannot absorb. Version 1
  /// was the flat `[{ id, word, translation }]` array of the English-only build.
  static const int supportedSchemaVersion = 2;

  final int schemaVersion;

  /// Every language the file carries, in declaration order. Every entry is
  /// guaranteed to have a label for each of them.
  final List<String> languages;

  /// What to study when the user has not chosen, or chose a language this file
  /// does not carry.
  final String defaultTermLanguage;

  /// What to translate into when the system locale is not carried by this file.
  final String defaultTranslationLanguage;

  final List<WordJsonDto> entries;

  /// The pair actually usable with this file, closest to what was [preferred].
  ///
  /// Falls back per side rather than as a whole: a Spanish system locale should
  /// not also throw away the fact that the user studies English. The two are
  /// never allowed to coincide — a card whose word and translation are the same
  /// string asks nothing.
  ///
  /// Throws [FormatException] only for a file with a single language, which
  /// cannot produce a card at all.
  WordLanguages resolve(WordLanguages preferred) {
    final String term = languages.contains(preferred.term)
        ? preferred.term
        : defaultTermLanguage;

    return WordLanguages(
      term: term,
      translation: _translationFor(term, preferred),
    );
  }

  String _translationFor(String term, WordLanguages preferred) {
    if (preferred.translation != term &&
        languages.contains(preferred.translation)) {
      return preferred.translation;
    }
    if (defaultTranslationLanguage != term) {
      return defaultTranslationLanguage;
    }
    return languages.firstWhere(
      (String code) => code != term,
      orElse: () => throw FormatException('$term is the only language in file'),
    );
  }

  List<Word> toEntities(WordLanguages languages) => entries
      .map((WordJsonDto entry) => entry.toEntity(languages))
      .toList(growable: false);
}
