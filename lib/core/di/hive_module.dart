import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/storage/hive_boxes.dart';

/// Storage registrations.
///
/// `@preResolve` means the boxes are awaited during `configureDependencies()`,
/// i.e. before the first frame. A repository injects [HiveBoxes] and gets open
/// boxes — or nulls, if the disk said no; either way it never awaits an open.
@module
abstract class HiveModule {
  @preResolve
  @lazySingleton
  Future<HiveBoxes> get hiveBoxes => HiveBoxes.open();
}
