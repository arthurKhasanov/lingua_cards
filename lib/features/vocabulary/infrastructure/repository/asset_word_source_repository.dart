import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_source_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/dto/json/word/word_json_dto.dart';

/// The dictionary, read from the bundled asset and cached in memory.
///
/// **The dictionary is not copied into Hive.** `tech_stack.md` originally had a
/// `words` box holding the 50 entries; storing them buys nothing — the asset ships
/// with the binary and is always readable — while giving the app a second source
/// of truth that can disagree with the first. What the box still holds is
/// `seed_version`, which is what actually does the work: it tells `SeedVocabulary`
/// whether new words need to reach the unseen pool. Decision logged in
/// `docs/_core/decisions.md`.
@LazySingleton(as: WordSourceRepository)
class AssetWordSourceRepository implements WordSourceRepository {
  AssetWordSourceRepository(this._bundle);

  static const String assetPath = 'assets/data/words.json';

  /// `rootBundle` at runtime, a stub in tests — see `core/di/asset_module.dart`.
  final AssetBundle _bundle;

  List<Word>? _cache;

  @override
  Future<Result<List<Word>>> loadAll() async {
    final List<Word>? cached = _cache;
    if (cached != null) {
      return Ok<List<Word>>(cached);
    }

    try {
      final String raw = await _bundle.loadString(assetPath);
      final Object? decoded = jsonDecode(raw);

      if (decoded is! List) {
        return const Err<List<Word>>(
          EmptyDictionaryFailure(cause: 'words.json is not a JSON array'),
        );
      }

      final List<Word> words = decoded
          .map(
            (Object? entry) =>
                WordJsonDto.fromJson(entry! as Map<String, dynamic>).toEntity(),
          )
          .toList(growable: false);

      if (words.isEmpty) {
        return const Err<List<Word>>(
          EmptyDictionaryFailure(cause: 'words.json is empty'),
        );
      }

      _cache = words;
      return Ok<List<Word>>(words);
    } on Object catch (error) {
      // The boundary: nothing below this line ever throws at a use case.
      return Err<List<Word>>(EmptyDictionaryFailure(cause: error));
    }
  }
}
