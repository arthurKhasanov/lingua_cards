import 'dart:async';
import 'dart:developer';

import 'package:hive/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/core/storage/hive_boxes.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/answer_tally_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/answer_tally/answer_tally.dart';

/// The tally in Hive, with the last read cached in memory.
///
/// Same shape as `HiveStreakRepository`, and for the same reasons: the cache is
/// the ordering rather than an optimisation, and both counters go down in one
/// `putAll` so a crash between two writes cannot leave accuracy computed from a
/// half-written pair.
@LazySingleton(as: AnswerTallyRepository)
class HiveAnswerTallyRepository implements AnswerTallyRepository {
  HiveAnswerTallyRepository(this._boxes);

  static const String correctKey = 'correct';
  static const String wrongKey = 'wrong';

  final HiveBoxes _boxes;

  final StreamController<AnswerTally> _controller =
      StreamController<AnswerTally>.broadcast();

  AnswerTally? _tally;

  Box<dynamic>? get _box => _boxes.answers;

  @override
  Stream<AnswerTally> watch() => _controller.stream;

  @override
  Future<Result<AnswerTally>> read() async => Ok<AnswerTally>(_loaded());

  @override
  Future<Result<AnswerTally>> registerAnswer({required bool isCorrect}) async {
    final AnswerTally next = _loaded().withAnswer(isCorrect: isCorrect);
    _tally = next;
    _controller.add(next);

    final Result<void> written = await _persist(next);
    if (written case Err<void>(:final failure)) {
      return Err<AnswerTally>(failure);
    }

    return Ok<AnswerTally>(next);
  }

  AnswerTally _loaded() {
    return _tally ??= AnswerTally(
      correct: _readCount(correctKey),
      wrong: _readCount(wrongKey),
    );
  }

  int _readCount(String key) {
    final Box<dynamic>? box = _box;
    if (box == null) {
      // No storage: the tally reads as zero rather than as an error. Nothing the
      // user can act on, and the session works without it.
      return 0;
    }

    final Object? raw = box.get(key);
    return raw is int && raw >= 0 ? raw : 0;
  }

  Future<Result<void>> _persist(AnswerTally tally) async {
    final Box<dynamic>? box = _box;
    if (box == null) {
      return const Err<void>(
        VocabularyStorageFailure(cause: 'answers box unavailable'),
      );
    }

    try {
      await box.putAll(<String, int>{
        correctKey: tally.correct,
        wrongKey: tally.wrong,
      });
      return const Ok<void>(null);
    } on Object catch (error, stackTrace) {
      log(
        'writing the answer tally failed',
        name: 'HiveAnswerTallyRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return Err<void>(VocabularyStorageFailure(cause: error));
    }
  }

  Future<void> dispose() => _controller.close();
}
