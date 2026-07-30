import 'dart:async';

import 'package:lingua_cards/core/error/failure.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/answer_tally_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/streak_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_source_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/answer_tally/answer_tally.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// Hand-written in-memory fakes. No mocking package: these repositories are ten
/// lines each and a fake that can be read top to bottom beats a mock whose API
/// has to be learned (`tech_stack.md`).

class FakeWordSourceRepository implements WordSourceRepository {
  FakeWordSourceRepository(this.words, {this.failure});

  final List<Word> words;
  final Failure? failure;

  int loadAllCalls = 0;

  @override
  Future<Result<List<Word>>> loadAll() async {
    loadAllCalls++;
    final Failure? error = failure;
    if (error != null) {
      return Err<List<Word>>(error);
    }
    return Ok<List<Word>>(words);
  }
}

class FakeWordPoolRepository implements WordPoolRepository {
  FakeWordPoolRepository({
    Map<WordPool, List<String>>? pools,
    Map<String, int>? progress,
    this.readFailure,
    this.saveFailure,
  }) : snapshot = PoolsSnapshot(
         wordIdsByPool: pools ?? <WordPool, List<String>>{},
         progressByWordId: progress ?? <String, int>{},
       );

  PoolsSnapshot snapshot;
  final Failure? readFailure;
  final Failure? saveFailure;

  final List<PoolsSnapshot> saves = <PoolsSnapshot>[];
  final StreamController<PoolsSnapshot> _controller =
      StreamController<PoolsSnapshot>.broadcast();

  @override
  Stream<PoolsSnapshot> watch() => _controller.stream;

  @override
  Future<Result<PoolsSnapshot>> read() async {
    final Failure? error = readFailure;
    if (error != null) {
      return Err<PoolsSnapshot>(error);
    }
    return Ok<PoolsSnapshot>(snapshot);
  }

  @override
  Future<Result<void>> save(PoolsSnapshot next) async {
    saves.add(next);
    final Failure? error = saveFailure;
    if (error != null) {
      return Err<void>(error);
    }
    snapshot = next;
    _controller.add(next);
    return const Ok<void>(null);
  }

  void dispose() => _controller.close();
}

class FakeStreakRepository implements StreakRepository {
  FakeStreakRepository([this.streak = const Streak.initial()]);

  Streak streak;

  final List<bool> registered = <bool>[];
  final StreamController<Streak> _controller =
      StreamController<Streak>.broadcast();

  @override
  Stream<Streak> watch() => _controller.stream;

  @override
  Future<Result<Streak>> read() async => Ok<Streak>(streak);

  @override
  Future<Result<Streak>> registerAnswer({required bool isCorrect}) async {
    registered.add(isCorrect);
    streak = isCorrect ? streak.onCorrect() : streak.onWrong();
    _controller.add(streak);
    return Ok<Streak>(streak);
  }

  void dispose() => _controller.close();
}

class FakeAnswerTallyRepository implements AnswerTallyRepository {
  FakeAnswerTallyRepository([this.tally = const AnswerTally.empty()]);

  AnswerTally tally;

  final List<bool> registered = <bool>[];
  final StreamController<AnswerTally> _controller =
      StreamController<AnswerTally>.broadcast();

  @override
  Stream<AnswerTally> watch() => _controller.stream;

  @override
  Future<Result<AnswerTally>> read() async => Ok<AnswerTally>(tally);

  @override
  Future<Result<AnswerTally>> registerAnswer({required bool isCorrect}) async {
    registered.add(isCorrect);
    tally = tally.withAnswer(isCorrect: isCorrect);
    _controller.add(tally);
    return Ok<AnswerTally>(tally);
  }

  void dispose() => _controller.close();
}
