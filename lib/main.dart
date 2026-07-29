import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lingua_cards/core/app.dart';
import 'package:lingua_cards/core/di/injection.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/seed_vocabulary.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Storage is initialised before the container, because the container opens the
  // boxes as part of building itself. A failure here is not fatal: HiveBoxes
  // hands out nulls and the app runs on the asset dictionary with empty pools
  // (`product_spec.md` §9).
  try {
    await Hive.initFlutter();
  } on Object catch (error, stackTrace) {
    log(
      'Hive init failed — starting without persistence',
      name: 'main',
      error: error,
      stackTrace: stackTrace,
    );
  }

  await configureDependencies();

  // Seeding before the first frame, so home never shows a dictionary that is
  // half-loaded. Idempotent: on every launch after the first it finds nothing new
  // and writes nothing.
  //
  // Guarded, because nothing about seeding is worth a black screen: with empty
  // pools StartRound falls back to the asset dictionary anyway.
  try {
    await getIt<SeedVocabulary>()();
  } on Object catch (error, stackTrace) {
    log(
      'seeding failed — starting with whatever the pools hold',
      name: 'main',
      error: error,
      stackTrace: stackTrace,
    );
  }

  runApp(App());
}
