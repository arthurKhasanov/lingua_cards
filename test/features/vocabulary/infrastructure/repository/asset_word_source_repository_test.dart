import 'dart:convert';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_languages_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_languages/word_languages.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/dto/json/dictionary/dictionary_json_dto.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/dto/json/word/word_json_dto.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/asset_word_source_repository.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/platform_word_languages_repository.dart';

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

class _FixedLanguages implements WordLanguagesRepository {
  _FixedLanguages(this.preferred);

  @override
  WordLanguages preferred;
}

const WordLanguages _enRu = WordLanguages(term: 'en', translation: 'ru');

Map<String, Object?> _dictionary({
  List<String> languages = const <String>['en', 'ru'],
  String defaultTerm = 'en',
  String defaultTranslation = 'ru',
  List<Map<String, Object?>>? entries,
}) {
  return <String, Object?>{
    'schemaVersion': 2,
    'languages': languages,
    'defaultTermLanguage': defaultTerm,
    'defaultTranslationLanguage': defaultTranslation,
    'entries':
        entries ??
        <Map<String, Object?>>[
          <String, Object?>{
            'id': 'a',
            'terms': <String, String>{'en': 'window', 'ru': 'окно'},
          },
        ],
  };
}

AssetWordSourceRepository _repository(
  AssetBundle bundle, [
  WordLanguages languages = _enRu,
]) {
  return AssetWordSourceRepository(bundle, _FixedLanguages(languages));
}

void main() {
  final TestWidgetsFlutterBinding binding =
      TestWidgetsFlutterBinding.ensureInitialized();

  group('PlatformWordLanguagesRepository', () {
    tearDown(binding.platformDispatcher.clearLocaleTestValue);

    test('translates into the system language, whatever it is', () {
      final PlatformWordLanguagesRepository repository =
          PlatformWordLanguagesRepository(binding.platformDispatcher);

      binding.platformDispatcher.localeTestValue = const Locale('es', 'MX');
      expect(
        repository.preferred,
        const WordLanguages(term: 'en', translation: 'es'),
      );

      // No caching: the system language can change under a running app.
      binding.platformDispatcher.localeTestValue = const Locale('ru');
      expect(repository.preferred, _enRu);
    });
  });

  group('WordJsonDto', () {
    test('maps an entry onto a word for the pair it is asked about', () {
      final WordJsonDto dto = WordJsonDto.fromJson(<String, dynamic>{
        'id': '678d7bf7-dc9e-4915-9c73-26587fbd0e34',
        'terms': <String, dynamic>{
          'en': 'window',
          'ru': 'окно',
          'es': 'ventana',
        },
      });

      final Word studyingEnglish = dto.toEntity(_enRu);
      expect(studyingEnglish.id, '678d7bf7-dc9e-4915-9c73-26587fbd0e34');
      expect(studyingEnglish.word, 'window');
      expect(studyingEnglish.translation, 'окно');

      // The same entry, read the other way round: nothing in the data says
      // which language is the one being learned.
      final Word studyingSpanish = dto.toEntity(
        const WordLanguages(term: 'es', translation: 'ru'),
      );
      expect(studyingSpanish.word, 'ventana');
      expect(studyingSpanish.translation, 'окно');
      expect(studyingSpanish.id, studyingEnglish.id);
    });

    test('rejects a wrong shape instead of guessing', () {
      expect(
        () => WordJsonDto.fromJson(<String, dynamic>{
          'id': 1,
          'terms': <String, dynamic>{'en': 'window'},
        }),
        throwsFormatException,
      );
      expect(
        () => WordJsonDto.fromJson(<String, dynamic>{'id': 'a'}),
        throwsFormatException,
      );
      expect(
        () => WordJsonDto.fromJson(<String, dynamic>{
          'id': 'a',
          'terms': <String, dynamic>{'en': ''},
        }),
        throwsFormatException,
      );
    });

    test('a language the entry does not carry is a failure, not a blank', () {
      final WordJsonDto dto = WordJsonDto.fromJson(<String, dynamic>{
        'id': 'a',
        'terms': <String, dynamic>{'en': 'window', 'ru': 'окно'},
      });

      expect(
        () => dto.toEntity(const WordLanguages(term: 'en', translation: 'es')),
        throwsFormatException,
      );
    });
  });

  group('DictionaryJsonDto', () {
    test('demands every entry cover every declared language', () {
      // Declaring a language and forgetting to translate fifty words is the one
      // mistake adding a language invites.
      expect(
        () => DictionaryJsonDto.fromJson(<String, dynamic>{
          ..._dictionary(languages: <String>['en', 'ru', 'es']),
        }),
        throwsFormatException,
      );
    });

    test('rejects a schema version it was not written for', () {
      expect(
        () => DictionaryJsonDto.fromJson(<String, dynamic>{
          ..._dictionary(),
          'schemaVersion': 1,
        }),
        throwsFormatException,
      );
    });

    test('rejects defaults that are not declared or coincide', () {
      expect(
        () => DictionaryJsonDto.fromJson(<String, dynamic>{
          ..._dictionary(defaultTranslation: 'es'),
        }),
        throwsFormatException,
      );
      expect(
        () => DictionaryJsonDto.fromJson(<String, dynamic>{
          ..._dictionary(defaultTranslation: 'en'),
        }),
        throwsFormatException,
      );
    });

    group('resolve', () {
      final DictionaryJsonDto dictionary = DictionaryJsonDto.fromJson(
        <String, dynamic>{..._dictionary()},
      );

      test('keeps a pair the file can serve', () {
        expect(dictionary.resolve(_enRu), _enRu);
      });

      test('falls back per side, not as a whole', () {
        // A Spanish phone still studies English: only the side the file cannot
        // serve is replaced.
        expect(
          dictionary.resolve(
            const WordLanguages(term: 'en', translation: 'es'),
          ),
          _enRu,
        );
        expect(
          dictionary.resolve(
            const WordLanguages(term: 'es', translation: 'ru'),
          ),
          _enRu,
        );
      });

      test('never lets the two sides coincide', () {
        // An English phone studying English would otherwise get cards reading
        // «window / window», which ask nothing.
        expect(
          dictionary.resolve(
            const WordLanguages(term: 'en', translation: 'en'),
          ),
          _enRu,
        );
        expect(
          dictionary.resolve(
            const WordLanguages(term: 'ru', translation: 'ru'),
          ),
          const WordLanguages(term: 'ru', translation: 'en'),
        );
      });
    });
  });

  group('AssetWordSourceRepository', () {
    test('reads all 50 words from the real asset', () async {
      final AssetWordSourceRepository repository = _repository(rootBundle);

      final Result<List<Word>> result = await repository.loadAll();
      final List<Word> words = (result as Ok<List<Word>>).value;

      expect(words, hasLength(50));
      // Both invariants the false-translation mechanic rests on. Broken by a
      // careless edit to the dataset, and nothing else would notice.
      expect(words.map((Word w) => w.id).toSet(), hasLength(50));
      expect(words.map((Word w) => w.translation).toSet(), hasLength(50));
      // The same has to hold for the side shown on the card, or two words could
      // share a front and the answer would be ambiguous.
      expect(words.map((Word w) => w.word).toSet(), hasLength(50));
    });

    test('the real asset serves a Russian phone learning English', () async {
      final AssetWordSourceRepository repository = _repository(rootBundle);

      final List<Word> words =
          (await repository.loadAll() as Ok<List<Word>>).value;

      expect(words.first.word, 'window');
      expect(words.first.translation, 'окно');
    });

    test('caches, so fifty cards do not re-read the asset', () async {
      final _StubBundle bundle = _StubBundle(jsonEncode(_dictionary()));
      final AssetWordSourceRepository repository = _repository(bundle);

      await repository.loadAll();
      await repository.loadAll();

      expect(bundle.loads, 1);
    });

    test(
      'a change of pair re-maps the same parse, it does not re-read',
      () async {
        final _StubBundle bundle = _StubBundle(
          jsonEncode(
            _dictionary(
              entries: <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'a',
                  'terms': <String, String>{'en': 'window', 'ru': 'окно'},
                },
              ],
            ),
          ),
        );
        final _FixedLanguages languages = _FixedLanguages(_enRu);
        final AssetWordSourceRepository repository = AssetWordSourceRepository(
          bundle,
          languages,
        );

        final List<Word> english =
            (await repository.loadAll() as Ok<List<Word>>).value;
        languages.preferred = const WordLanguages(
          term: 'ru',
          translation: 'en',
        );
        final List<Word> russian =
            (await repository.loadAll() as Ok<List<Word>>).value;

        expect(bundle.loads, 1);
        expect(english.single.word, 'window');
        expect(russian.single.word, 'окно');
        // The id survives the switch — pools and progress are keyed by it.
        expect(russian.single.id, english.single.id);
      },
    );

    test('a broken asset gives Err, not an exception', () async {
      final AssetWordSourceRepository repository = _repository(
        _StubBundle('{ not json at all'),
      );

      final Result<List<Word>> result = await repository.loadAll();

      expect(
        (result as Err<List<Word>>).failure,
        isA<EmptyDictionaryFailure>(),
      );
    });

    test('a bare JSON array — the version 1 shape — gives Err', () async {
      final AssetWordSourceRepository repository = _repository(
        _StubBundle('[{"id": "a", "word": "window", "translation": "окно"}]'),
      );

      expect(await repository.loadAll(), isA<Err<List<Word>>>());
    });

    test(
      'no entries gives Err: there is nothing to build a card from',
      () async {
        final AssetWordSourceRepository repository = _repository(
          _StubBundle(
            jsonEncode(_dictionary(entries: const <Map<String, Object?>>[])),
          ),
        );

        expect(await repository.loadAll(), isA<Err<List<Word>>>());
      },
    );

    test('one malformed entry fails the whole load', () async {
      // Loading 49 of 50 words silently would leave a hole nobody would notice
      // until a pool referenced the missing id.
      final AssetWordSourceRepository repository = _repository(
        _StubBundle(
          jsonEncode(
            _dictionary(
              entries: <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'a',
                  'terms': <String, String>{'en': 'window', 'ru': 'окно'},
                },
                <String, Object?>{
                  'id': 'b',
                  'terms': <String, String>{'en': 'chair'},
                },
              ],
            ),
          ),
        ),
      );

      expect(await repository.loadAll(), isA<Err<List<Word>>>());
    });
  });
}
