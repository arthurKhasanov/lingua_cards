import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/di/injection.config.dart';

final GetIt getIt = GetIt.instance;

/// Builds the container. Async because the Hive boxes are `@preResolve`d: they
/// are open before `runApp`, so no screen ever waits on storage.
///
/// Tests do not call this. Dependencies go into constructors directly
/// (`architecture.md` §8) — a test that needs a container is a test that has
/// stopped testing its unit.
@InjectableInit()
Future<void> configureDependencies() => getIt.init();
