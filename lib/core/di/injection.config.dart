// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:lingua_cards/core/di/hive_module.dart' as _i435;
import 'package:lingua_cards/core/router/app_router.dart' as _i981;
import 'package:lingua_cards/core/storage/hive_boxes.dart' as _i643;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final hiveModule = _$HiveModule();
    await gh.lazySingletonAsync<_i643.HiveBoxes>(
      () => hiveModule.hiveBoxes,
      preResolve: true,
    );
    gh.lazySingleton<_i981.AppRouter>(() => _i981.AppRouter());
    return this;
  }
}

class _$HiveModule extends _i435.HiveModule {}
