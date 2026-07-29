import 'dart:developer';

import 'package:hive/hive.dart';

/// The three Hive boxes of `architecture.md` §11, opened before `runApp`.
///
/// Holds nullable boxes on purpose: a box that failed to open is `null`, and the
/// repository above turns that into a `StorageFailure`, which degrades to
/// "empty pools, words from the asset, best streak zero" (`product_spec.md` §9).
/// Storage never takes the app down with it, and the decision is made here once
/// instead of in every repository.
///
/// No `TypeAdapter`: `hive_generator` is incompatible with
/// `auto_route_generator` over analyzer (`tech_stack.md`). Values are native
/// `List`/`Map`, parsed by DTOs in `infrastructure`.
class HiveBoxes {
  const HiveBoxes({
    required this.words,
    required this.pools,
    required this.streak,
  });

  static const String wordsBoxName = 'words';
  static const String poolsBoxName = 'pools';
  static const String streakBoxName = 'streak';

  /// Opens all three, each on its own: a partial failure costs one box, not all.
  static Future<HiveBoxes> open() async {
    return HiveBoxes(
      words: await _open(wordsBoxName),
      pools: await _open(poolsBoxName),
      streak: await _open(streakBoxName),
    );
  }

  static Future<Box<dynamic>?> _open(String name) async {
    try {
      return await Hive.openBox<dynamic>(name);
    } on Object catch (error, stackTrace) {
      // Logged, not surfaced: the user is never shown a storage error.
      log(
        'Hive box "$name" failed to open',
        name: 'HiveBoxes',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Dictionary and its `seed_version`.
  final Box<dynamic>? words;

  /// Three pools of word ids plus the per-word progress map.
  final Box<dynamic>? pools;

  /// Best streak.
  final Box<dynamic>? streak;
}
