import 'package:lingua_cards/features/vocabulary/domain/value_object/word_languages/word_languages.dart';

/// Which language pair the dictionary should be read in right now.
///
/// A preference, not a guarantee: the pair is what the user asked for, and the
/// dictionary has the last word — it may not carry the language they asked for
/// (see `DictionaryJsonDto.resolve`).
///
/// Synchronous on purpose. Both halves are already in memory by the time a round
/// starts — the system locale is a platform property, the studied language a
/// setting read at startup — and an `await` here would put a language lookup on
/// the path of every card.
abstract interface class WordLanguagesRepository {
  WordLanguages get preferred;
}
