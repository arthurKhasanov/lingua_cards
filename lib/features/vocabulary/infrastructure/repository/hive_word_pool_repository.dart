import 'dart:async';
import 'dart:developer';

import 'package:hive/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/core/storage/hive_boxes.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/domain/error/vocabulary/vocabulary_failure.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';

/// Pools and per-word progress in Hive.
///
/// Values are native `List`/`Map` — no `TypeAdapter`, because `hive_generator`
/// cannot coexist with `auto_route_generator` (`tech_stack.md`). This class is the
/// only place that knows the key names.
///
/// Writes happen after every answer, not on exit: the process can be killed at any
/// moment. A box that failed to open is `null`, and then reads degrade to empty
/// pools and writes return `Err` — the session continues either way.
@LazySingleton(as: WordPoolRepository)
class HiveWordPoolRepository implements WordPoolRepository {
  HiveWordPoolRepository(this._boxes);

  static const String progressKey = 'progress';

  final HiveBoxes _boxes;

  final StreamController<PoolsSnapshot> _controller =
      StreamController<PoolsSnapshot>.broadcast();

  Box<dynamic>? get _box => _boxes.pools;

  @override
  Stream<PoolsSnapshot> watch() => _controller.stream;

  @override
  Future<Result<PoolsSnapshot>> read() async {
    final Box<dynamic>? box = _box;
    if (box == null) {
      return const Err<PoolsSnapshot>(
        VocabularyStorageFailure(cause: 'pools box unavailable'),
      );
    }

    try {
      return Ok<PoolsSnapshot>(_snapshotOf(box));
    } on Object catch (error, stackTrace) {
      log(
        'reading pools failed',
        name: 'HiveWordPoolRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return Err<PoolsSnapshot>(VocabularyStorageFailure(cause: error));
    }
  }

  @override
  Future<Result<void>> save(PoolsSnapshot snapshot) async {
    final Box<dynamic>? box = _box;
    if (box == null) {
      // Nowhere to write. The answer still counted for this session; the user is
      // never shown a storage error (`product_spec.md` §9).
      _controller.add(snapshot);
      return const Err<void>(
        VocabularyStorageFailure(cause: 'pools box unavailable'),
      );
    }

    try {
      await box.putAll(<String, Object>{
        for (final WordPool pool in WordPool.values)
          pool.name: snapshot.idsIn(pool),
        progressKey: snapshot.progressByWordId,
      });
      _controller.add(snapshot);
      return const Ok<void>(null);
    } on Object catch (error, stackTrace) {
      log(
        'writing pools failed — the progress of this answer is lost',
        name: 'HiveWordPoolRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return Err<void>(VocabularyStorageFailure(cause: error));
    }
  }

  PoolsSnapshot _snapshotOf(Box<dynamic> box) {
    return PoolsSnapshot(
      wordIdsByPool: <WordPool, List<String>>{
        for (final WordPool pool in WordPool.values)
          pool: _stringList(box.get(pool.name)),
      },
      progressByWordId: _progressMap(box.get(progressKey)),
    );
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) {
      return const <String>[];
    }
    return raw.whereType<String>().toList(growable: false);
  }

  static Map<String, int> _progressMap(Object? raw) {
    if (raw is! Map) {
      return const <String, int>{};
    }
    return <String, int>{
      for (final MapEntry<Object?, Object?> entry in raw.entries)
        if (entry.key is String && entry.value is int)
          entry.key! as String: entry.value! as int,
    };
  }

  /// Closes the broadcast controller. Called by `get_it` when the container is
  /// reset; in production the repository outlives the app.
  Future<void> dispose() => _controller.close();
}
