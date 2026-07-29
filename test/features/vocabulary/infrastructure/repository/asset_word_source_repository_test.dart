import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/dto/json/word/word_json_dto.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/asset_word_source_repository.dart';

/// Serves a fixed string for any asset path.
class _StubBundle extends CachingAssetBundle {
  _StubBundle(this.content);

  final String content;

  int loads = 0;

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    loads++;
    return content;
  }

  @override
  Future<ByteData> load(String key) async {
    return ByteData.sublistView(utf8.encode(content));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WordJsonDto', () {
    test('maps a well-formed entry onto a word', () {
      final Word word = WordJsonDto.fromJson(<String, dynamic>{
        'id': '678d7bf7-dc9e-4915-9c73-26587fbd0e34',
        'word': 'window',
        'translation': 'окно',
      }).toEntity();

      expect(word.id, '678d7bf7-dc9e-4915-9c73-26587fbd0e34');
      expect(word.word, 'window');
      expect(word.translation, 'окно');
    });

    test('rejects a wrong shape instead of guessing', () {
      expect(
        () => WordJsonDto.fromJson(<String, dynamic>{
          'id': 1,
          'word': 'window',
          'translation': 'окно',
        }),
        throwsFormatException,
      );
      expect(
        () => WordJsonDto.fromJson(<String, dynamic>{'word': 'window'}),
        throwsFormatException,
      );
      expect(
        () => WordJsonDto.fromJson(<String, dynamic>{
          'id': 'x',
          'word': '',
          'translation': 'окно',
        }),
        throwsFormatException,
      );
    });
  });

  group('AssetWordSourceRepository', () {
    test('reads all 50 words from the real asset', () async {
      final AssetWordSourceRepository repository = AssetWordSourceRepository(
        rootBundle,
      );

      final Result<List<Word>> result = await repository.loadAll();
      final List<Word> words = (result as Ok<List<Word>>).value;

      expect(words, hasLength(50));
      // Both invariants the false-translation mechanic rests on. Broken by a
      // careless edit to the dataset, and nothing else would notice.
      expect(words.map((Word w) => w.id).toSet(), hasLength(50));
      expect(words.map((Word w) => w.translation).toSet(), hasLength(50));
    });

    test('caches, so fifty cards do not re-read the asset', () async {
      final _StubBundle bundle = _StubBundle(
        jsonEncode(<Map<String, String>>[
          <String, String>{'id': 'a', 'word': 'window', 'translation': 'окно'},
        ]),
      );
      final AssetWordSourceRepository repository = AssetWordSourceRepository(
        bundle,
      );

      await repository.loadAll();
      await repository.loadAll();

      expect(bundle.loads, 1);
    });

    test('a broken asset gives Err, not an exception', () async {
      final AssetWordSourceRepository repository = AssetWordSourceRepository(
        _StubBundle('{ not json at all'),
      );

      final Result<List<Word>> result = await repository.loadAll();

      expect(
        (result as Err<List<Word>>).failure,
        isA<EmptyDictionaryFailure>(),
      );
    });

    test('a JSON object instead of an array gives Err', () async {
      final AssetWordSourceRepository repository = AssetWordSourceRepository(
        _StubBundle('{"words": []}'),
      );

      expect(await repository.loadAll(), isA<Err<List<Word>>>());
    });

    test(
      'an empty array gives Err: there is nothing to build a card from',
      () async {
        final AssetWordSourceRepository repository = AssetWordSourceRepository(
          _StubBundle('[]'),
        );

        expect(await repository.loadAll(), isA<Err<List<Word>>>());
      },
    );

    test('one malformed entry fails the whole load', () async {
      // Loading 49 of 50 words silently would leave a hole nobody would notice
      // until a pool referenced the missing id.
      final AssetWordSourceRepository repository = AssetWordSourceRepository(
        _StubBundle(
          jsonEncode(<Map<String, Object>>[
            <String, Object>{
              'id': 'a',
              'word': 'window',
              'translation': 'окно',
            },
            <String, Object>{'id': 'b', 'word': 'chair'},
          ]),
        ),
      );

      expect(await repository.loadAll(), isA<Err<List<Word>>>());
    });
  });
}
