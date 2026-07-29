import 'dart:math';

import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_source_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/round/round.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/helpers/round_builder.dart';

/// Replays **the same** round: the same ten words, including the ones that became
/// learned along the way. Order and proposed translations are picked anew.
///
/// A separate use case rather than a `topUp: false` flag on [StartRound], and the
/// difference is not stylistic: this class has **no `WordPoolRepository` at all**.
/// It physically cannot top up a pool, move a word or write progress, so "restart
/// must not consume ten fresh words" stops being a promise the caller keeps and
/// becomes something the type cannot express. A boolean would have worked exactly
/// as long as everyone remembered to pass it.
///
/// Progress ticks on the cards are rebuilt by the bloc from current values, so a
/// word learned in the previous round shows three ticks here — not the snapshot it
/// had when the round started.
@injectable
class RestartRound {
  const RestartRound({
    required WordSourceRepository wordSource,
    required Random random,
  }) : _wordSource = wordSource,
       _random = random;

  final WordSourceRepository _wordSource;
  final Random _random;

  Future<Result<Round>> call(List<String> wordIds) async {
    if (wordIds.isEmpty) {
      return const Err<Round>(EmptyDictionaryFailure());
    }

    final Result<List<Word>> wordsResult = await _wordSource.loadAll();
    final List<Word> dictionary;
    switch (wordsResult) {
      case Ok<List<Word>>(:final List<Word> value):
        dictionary = value;
      case Err<List<Word>>(:final failure):
        return Err<Round>(failure);
    }

    final Map<String, Word> byId = <String, Word>{
      for (final Word word in dictionary) word.id: word,
    };
    final List<Word> roundWords = wordIds
        .map((String id) => byId[id])
        .whereType<Word>()
        .toList(growable: false);

    if (roundWords.isEmpty) {
      return const Err<Round>(EmptyDictionaryFailure());
    }

    return Ok<Round>(
      RoundBuilder.build(
        roundWords: roundWords,
        dictionary: dictionary,
        random: _random,
      ),
    );
  }
}
