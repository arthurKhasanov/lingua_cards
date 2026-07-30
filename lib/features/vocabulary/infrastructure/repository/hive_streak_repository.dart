import 'dart:async';
import 'dart:developer';
import 'dart:math' show max;

import 'package:hive/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/core/storage/hive_boxes.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/streak_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

/// Both numbers in Hive, with the last read cached in memory.
///
/// Holding the streak here rather than in a bloc is what makes it survive a
/// *screen*: a bloc is recreated together with the screen it belongs to. Writing
/// it is what makes it survive a *launch* (revision 2026-07-30) — the current
/// value used to be memory only, and a cold start dropped a run of correct
/// answers with nothing to tell the user why.
///
/// The cache is not an optimisation, it is the ordering: `registerAnswer` reads
/// the previous streak, applies the transition and writes the result, and a read
/// straight from the box between two swipes would be a second source of the same
/// number.
@LazySingleton(as: StreakRepository)
class HiveStreakRepository implements StreakRepository {
  HiveStreakRepository(this._boxes);

  static const String bestKey = 'best';
  static const String currentKey = 'current';

  final HiveBoxes _boxes;

  final StreamController<Streak> _controller =
      StreamController<Streak>.broadcast();

  /// Null until the first read: the box is opened before this class exists, but
  /// reading it lazily keeps construction free of I/O.
  Streak? _streak;

  Box<dynamic>? get _box => _boxes.streak;

  @override
  Stream<Streak> watch() => _controller.stream;

  @override
  Future<Result<Streak>> read() async => Ok<Streak>(_loaded());

  @override
  Future<Result<Streak>> registerAnswer({required bool isCorrect}) async {
    final Streak previous = _loaded();
    final Streak next = isCorrect ? previous.onCorrect() : previous.onWrong();
    _streak = next;
    _controller.add(next);

    // Written on every answer now, including the wrong one that zeroes the run:
    // a reset that is not persisted would resurrect the old streak on the next
    // launch, which is worse than losing it. One small write per swipe, on a
    // local box, next to the pools write that already happens there.
    final Result<void> written = await _persist(next);
    if (written case Err<void>(:final failure)) {
      return Err<Streak>(failure);
    }

    return Ok<Streak>(next);
  }

  Streak _loaded() {
    return _streak ??= Streak(
      current: _readCount(currentKey),
      // A stored current above the record can only come from a corrupted box, and
      // the invariant «the record is the maximum» is cheaper to restore here than
      // to explain to the user.
      best: max(_readCount(bestKey), _readCount(currentKey)),
    );
  }

  int _readCount(String key) {
    final Box<dynamic>? box = _box;
    if (box == null) {
      // No storage: the streak reads as zero rather than as an error. Nothing the
      // user can act on, and the session works without it.
      return 0;
    }

    final Object? raw = box.get(key);
    return raw is int && raw >= 0 ? raw : 0;
  }

  Future<Result<void>> _persist(Streak streak) async {
    final Box<dynamic>? box = _box;
    if (box == null) {
      return const Err<void>(
        VocabularyStorageFailure(cause: 'streak box unavailable'),
      );
    }

    try {
      // One `putAll`, not two `put`s: a crash between them would leave a current
      // streak above the record.
      await box.putAll(<String, int>{
        currentKey: streak.current,
        bestKey: streak.best,
      });
      return const Ok<void>(null);
    } on Object catch (error, stackTrace) {
      log(
        'writing the streak failed',
        name: 'HiveStreakRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return Err<void>(VocabularyStorageFailure(cause: error));
    }
  }

  Future<void> dispose() => _controller.close();
}
