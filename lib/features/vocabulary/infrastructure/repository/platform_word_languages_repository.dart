import 'dart:ui';

import 'package:injectable/injectable.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_languages_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_languages/word_languages.dart';

/// The language pair as the platform reports it.
///
/// The interface language is never chosen inside the app: it is the system
/// locale, and `MaterialApp` resolves it the same way for the UI. The studied
/// language is the opposite kind of value — a deliberate choice — and until
/// there is a screen for it, it is the constant below. When `settings` grows a
/// language picker, that feature registers its own implementation and this file
/// stops being reachable; nothing else in `vocabulary` changes.
@LazySingleton(as: WordLanguagesRepository)
class PlatformWordLanguagesRepository implements WordLanguagesRepository {
  PlatformWordLanguagesRepository(this._dispatcher);

  /// The only language the dataset can teach today. Not a fallback — the
  /// dictionary has its own, declared in the asset.
  static const String studiedLanguage = 'en';

  /// Injected rather than read off `PlatformDispatcher.instance`, so a test can
  /// pretend to be a Spanish phone — see `core/di/platform_module.dart`.
  final PlatformDispatcher _dispatcher;

  @override
  WordLanguages get preferred => WordLanguages(
    term: studiedLanguage,
    translation: _dispatcher.locale.languageCode,
  );
}
