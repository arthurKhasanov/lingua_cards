import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lingua_cards/core/app.dart';
import 'package:lingua_cards/core/di/injection.dart';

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

  runApp(App());
}
