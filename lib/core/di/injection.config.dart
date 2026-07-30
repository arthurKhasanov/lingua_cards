// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:math' as _i407;
import 'dart:ui' as _i264;

import 'package:flutter/services.dart' as _i281;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:lingua_cards/core/di/asset_module.dart' as _i713;
import 'package:lingua_cards/core/di/hive_module.dart' as _i435;
import 'package:lingua_cards/core/di/platform_module.dart' as _i767;
import 'package:lingua_cards/core/di/random_module.dart' as _i1007;
import 'package:lingua_cards/core/router/app_router.dart' as _i981;
import 'package:lingua_cards/core/storage/hive_boxes.dart' as _i643;
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart'
    as _i46;
import 'package:lingua_cards/features/settings/application/repository/settings_repository.dart'
    as _i477;
import 'package:lingua_cards/features/settings/infrastructure/repository/hive_settings_repository.dart'
    as _i634;
import 'package:lingua_cards/features/settings/presentation/controller/bloc/settings/settings_bloc.dart'
    as _i136;
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart'
    as _i469;
import 'package:lingua_cards/features/vocabulary/application/repository/answer_tally_repository.dart'
    as _i987;
import 'package:lingua_cards/features/vocabulary/application/repository/streak_repository.dart'
    as _i1018;
import 'package:lingua_cards/features/vocabulary/application/repository/word_languages_repository.dart'
    as _i739;
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart'
    as _i774;
import 'package:lingua_cards/features/vocabulary/application/repository/word_source_repository.dart'
    as _i18;
import 'package:lingua_cards/features/vocabulary/application/use_case/restart_round.dart'
    as _i75;
import 'package:lingua_cards/features/vocabulary/application/use_case/seed_vocabulary.dart'
    as _i154;
import 'package:lingua_cards/features/vocabulary/application/use_case/start_round.dart'
    as _i353;
import 'package:lingua_cards/features/vocabulary/application/use_case/submit_answer.dart'
    as _i535;
import 'package:lingua_cards/features/vocabulary/application/use_case/watch_stats.dart'
    as _i893;
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/asset_word_source_repository.dart'
    as _i648;
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/hive_answer_tally_repository.dart'
    as _i814;
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/hive_streak_repository.dart'
    as _i36;
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/hive_word_pool_repository.dart'
    as _i216;
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/platform_word_languages_repository.dart'
    as _i1073;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final assetModule = _$AssetModule();
    final hiveModule = _$HiveModule();
    final platformModule = _$PlatformModule();
    final randomModule = _$RandomModule();
    gh.lazySingleton<_i281.AssetBundle>(() => assetModule.assetBundle);
    await gh.lazySingletonAsync<_i643.HiveBoxes>(
      () => hiveModule.hiveBoxes,
      preResolve: true,
    );
    gh.lazySingleton<_i264.PlatformDispatcher>(
      () => platformModule.platformDispatcher,
    );
    gh.lazySingleton<_i407.Random>(() => randomModule.random);
    gh.lazySingleton<_i981.AppRouter>(() => _i981.AppRouter());
    gh.lazySingleton<_i987.AnswerTallyRepository>(
      () => _i814.HiveAnswerTallyRepository(gh<_i643.HiveBoxes>()),
    );
    gh.lazySingleton<_i1018.StreakRepository>(
      () => _i36.HiveStreakRepository(gh<_i643.HiveBoxes>()),
    );
    gh.lazySingleton<_i477.SettingsRepository>(
      () => _i634.HiveSettingsRepository(gh<_i643.HiveBoxes>()),
    );
    gh.lazySingleton<_i774.WordPoolRepository>(
      () => _i216.HiveWordPoolRepository(gh<_i643.HiveBoxes>()),
    );
    gh.lazySingleton<_i739.WordLanguagesRepository>(
      () => _i1073.PlatformWordLanguagesRepository(
        gh<_i264.PlatformDispatcher>(),
      ),
    );
    gh.lazySingleton<_i136.SettingsBloc>(
      () => _i136.SettingsBloc(settings: gh<_i477.SettingsRepository>()),
    );
    gh.factory<_i535.SubmitAnswer>(
      () => _i535.SubmitAnswer(
        pools: gh<_i774.WordPoolRepository>(),
        streaks: gh<_i1018.StreakRepository>(),
        tally: gh<_i987.AnswerTallyRepository>(),
      ),
    );
    gh.lazySingleton<_i18.WordSourceRepository>(
      () => _i648.AssetWordSourceRepository(
        gh<_i281.AssetBundle>(),
        gh<_i739.WordLanguagesRepository>(),
      ),
    );
    gh.factory<_i75.RestartRound>(
      () => _i75.RestartRound(
        wordSource: gh<_i18.WordSourceRepository>(),
        random: gh<_i407.Random>(),
      ),
    );
    gh.factory<_i353.StartRound>(
      () => _i353.StartRound(
        wordSource: gh<_i18.WordSourceRepository>(),
        pools: gh<_i774.WordPoolRepository>(),
        random: gh<_i407.Random>(),
      ),
    );
    gh.factory<_i154.SeedVocabulary>(
      () => _i154.SeedVocabulary(
        wordSource: gh<_i18.WordSourceRepository>(),
        pools: gh<_i774.WordPoolRepository>(),
      ),
    );
    gh.factory<_i469.StudyBloc>(
      () => _i469.StudyBloc(
        startRound: gh<_i353.StartRound>(),
        restartRound: gh<_i75.RestartRound>(),
        submitAnswer: gh<_i535.SubmitAnswer>(),
        streaks: gh<_i1018.StreakRepository>(),
        pools: gh<_i774.WordPoolRepository>(),
      ),
    );
    gh.factory<_i893.WatchStats>(
      () => _i893.WatchStats(
        pools: gh<_i774.WordPoolRepository>(),
        streaks: gh<_i1018.StreakRepository>(),
        tally: gh<_i987.AnswerTallyRepository>(),
        wordSource: gh<_i18.WordSourceRepository>(),
      ),
    );
    gh.factory<_i46.StatisticsBloc>(
      () => _i46.StatisticsBloc(watchStats: gh<_i893.WatchStats>()),
    );
    return this;
  }
}

class _$AssetModule extends _i713.AssetModule {}

class _$HiveModule extends _i435.HiveModule {}

class _$PlatformModule extends _i767.PlatformModule {}

class _$RandomModule extends _i1007.RandomModule {}
