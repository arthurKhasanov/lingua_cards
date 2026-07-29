import 'dart:async';
import 'dart:developer';

import 'package:hive/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/core/storage/hive_boxes.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/streak_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

/// The record in Hive, the current streak in memory.
///
/// Splitting the two is the point of this class. The record must survive a restart,
/// the current value must survive a *screen* — and a bloc cannot give it that,
/// because it is recreated together with its screen. Holding the current streak
/// here means stepping out to home and back does not zero it, while a cold launch
/// does, which is exactly what the spec asks for.
@LazySingleton(as: StreakRepository)
class HiveStreakRepository implements StreakRepository {
  HiveStreakRepository(this._boxes);

  static const String bestKey = 'best';

  final HiveBoxes _boxes;

  final StreamController<Streak> _controller =
      StreamController<Streak>.broadcast();

  /// Null until the first read: the record is loaded lazily, the current value
  /// always starts at zero for this launch.
  Streak? _streak;

  Box<dynamic>? get _box => _boxes.streak;

  @override
  Stream<Streak> watch() => _controller.stream;

  @override
  Future<Result<Streak>> read() async {
    final Streak streak = _streak ??= Streak(current: 0, best: _readBest());
    return Ok<Streak>(streak);
  }

  @override
  Future<Result<Streak>> registerAnswer({required bool isCorrect}) async {
    final Streak previous = _streak ??= Streak(current: 0, best: _readBest());
    final Streak next = isCorrect ? previous.onCorrect() : previous.onWrong();
    _streak = next;
    _controller.add(next);

    // Persisted only when the record actually grew: a wrong answer has nothing to
    // write, and writing on every answer would be a write per swipe for nothing.
    if (next.best > previous.best) {
      final Result<void> written = await _persistBest(next.best);
      if (written case Err<void>(:final failure)) {
        return Err<Streak>(failure);
      }
    }

    return Ok<Streak>(next);
  }

  int _readBest() {
    final Box<dynamic>? box = _box;
    if (box == null) {
      // No storage: the record reads as zero rather than as an error. Nothing the
      // user can act on, and the session works without it.
      return 0;
    }

    final Object? raw = box.get(bestKey);
    return raw is int && raw >= 0 ? raw : 0;
  }

  Future<Result<void>> _persistBest(int best) async {
    final Box<dynamic>? box = _box;
    if (box == null) {
      return const Err<void>(
        VocabularyStorageFailure(cause: 'streak box unavailable'),
      );
    }

    try {
      await box.put(bestKey, best);
      return const Ok<void>(null);
    } on Object catch (error, stackTrace) {
      log(
        'writing the best streak failed',
        name: 'HiveStreakRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return Err<void>(VocabularyStorageFailure(cause: error));
    }
  }

  Future<void> dispose() => _controller.close();
}
