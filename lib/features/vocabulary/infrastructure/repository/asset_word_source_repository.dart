import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_languages_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_source_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_languages/word_languages.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/dto/json/dictionary/dictionary_json_dto.dart';

/// The dictionary, read from the bundled asset and cached in memory.
///
/// **The dictionary is not copied into Hive.** `tech_stack.md` originally had a
/// `words` box holding the 50 entries; storing them buys nothing — the asset ships
/// with the binary and is always readable — while giving the app a second source
/// of truth that can disagree with the first. What the box still holds is
/// `seed_version`, which is what actually does the work: it tells `SeedVocabulary`
/// whether new words need to reach the unseen pool. Decision logged in
/// `docs/_core/decisions.md`.
///
/// The asset carries every language at once, so the language pair is a read-time
/// choice, not a file. Ids do not depend on it: switching the studied language
/// re-labels the same fifty words and leaves pools and progress standing.
@LazySingleton(as: WordSourceRepository)
class AssetWordSourceRepository implements WordSourceRepository {
  AssetWordSourceRepository(this._bundle, this._languages);

  static const String assetPath = 'assets/data/words.json';

  /// `rootBundle` at runtime, a stub in tests — see `core/di/asset_module.dart`.
  final AssetBundle _bundle;

  final WordLanguagesRepository _languages;

  /// Parsed once — the shape is language-agnostic, so a change of pair costs a
  /// re-map of fifty entries, not a re-read of the asset.
  DictionaryJsonDto? _dictionary;

  /// Keyed by pair: the previous language is likely to come back (the user
  /// switches, looks, switches back) and fifty words are cheap to keep.
  final Map<WordLanguages, List<Word>> _cache = <WordLanguages, List<Word>>{};

  @override
  Future<Result<List<Word>>> loadAll() async {
    try {
      final DictionaryJsonDto dictionary =
          _dictionary ?? await _readDictionary();
      final WordLanguages languages = dictionary.resolve(_languages.preferred);

      final List<Word> cached = _cache[languages] ??= dictionary.toEntities(
        languages,
      );

      return Ok<List<Word>>(cached);
    } on Object catch (error) {
      // The boundary: nothing below this line ever throws at a use case.
      return Err<List<Word>>(EmptyDictionaryFailure(cause: error));
    }
  }

  Future<DictionaryJsonDto> _readDictionary() async {
    final String raw = await _bundle.loadString(assetPath);
    final Object? decoded = jsonDecode(raw);

    if (decoded is! Map<String, dynamic>) {
      throw FormatException('words.json is not a JSON object: $decoded');
    }

    return _dictionary = DictionaryJsonDto.fromJson(decoded);
  }
}
