import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';

/// The dictionary: all 50 words, whatever they physically come from.
///
/// Nothing here says "asset", "JSON" or "Hive" — swapping the source is one
/// registration in DI, and the screens never learn about it.
abstract interface class WordSourceRepository {
  /// All words known to the app.
  Future<Result<List<Word>>> loadAll();
}
