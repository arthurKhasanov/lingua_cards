import 'dart:developer';

import 'package:hive/hive.dart';

/// The Hive boxes of `architecture.md` §11, opened before `runApp`.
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
///
/// There is deliberately **no `words` box**. The dictionary lives in the bundled
/// asset and is read from there; copying it into Hive would only create a second
/// source of truth that can disagree with the first. Decision logged in
/// `docs/_core/decisions.md` (2026-07-30).
class HiveBoxes {
  const HiveBoxes({
    required this.pools,
    required this.streak,
    required this.answers,
    required this.settings,
  });

  static const String poolsBoxName = 'pools';
  static const String streakBoxName = 'streak';
  static const String answersBoxName = 'answers';
  static const String settingsBoxName = 'settings';

  /// Opens each on its own: a partial failure costs one box, not all of them.
  static Future<HiveBoxes> open() async {
    return HiveBoxes(
      pools: await _open(poolsBoxName),
      streak: await _open(streakBoxName),
      answers: await _open(answersBoxName),
      settings: await _open(settingsBoxName),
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

  /// Three pools of word ids plus the per-word progress map.
  final Box<dynamic>? pools;

  /// Current and best streak.
  final Box<dynamic>? streak;

  /// Right and wrong answers, all-time. Its own box rather than two more keys in
  /// `streak`: the box name is documentation, and «streak» holding a tally would
  /// be the kind of small lie that costs an hour a year from now.
  final Box<dynamic>? answers;

  /// The chosen theme mode. Preferences, not progress — a separate box so that
  /// clearing progress one day cannot take the user's theme with it.
  final Box<dynamic>? settings;
}
