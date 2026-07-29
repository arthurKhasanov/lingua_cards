# Done log — работа вне фич

Только слайсы: фундамент, сдача, кросс-фичевые рефакторинги. Отклонения по фичам живут в `lib/features/<name>/TASKS.md`.

## [2026-07-29] Слайс 01 — Foundation

**Собрано:** `lib/core/` целиком — `theme/` (`AppColors`, `AppShadows` как `ThemeExtension`; `AppTypography`, `AppSpacing`, `AppRadii`, `AppDurations`, `AppGesture` статикой; `AppTheme` на обе схемы), `error/` (`Failure`, `Result`), `l10n/` (ARB на 14 ключей + `l10n.yaml` + генерация), `di/` (`injection.dart`, `hive_module.dart`), `storage/hive_boxes.dart`, `router/app_router.dart` (два маршрута), `extensions/build_context_x.dart`, `widget/` (`AppShell`, `AppBackground`), `app.dart`, `main.dart`. Плюс роут-точки-заглушки `home_page.dart` и `study_page.dart`.

**Тесты:** 8 зелёных — зажим масштаба текста на 1.3 (при системном 2.0 и при 1.15), градиент над роутером, оба `ThemeExtension` в обеих схемах, iOS-типографика, прозрачный `scaffoldBackgroundColor`, Material-слоты, инверсия `onPrimary` в тёмной схеме.

**Проверка на устройстве:** iPhone SE (3rd gen), симулятор. Старт на `HomeRoute`, градиент виден; переключение системной темы меняет цвета без перезапуска; kill + повторный запуск — Hive переоткрывается, стартап чистый, ни одной записи об отказе бокса в логе. На физическом iPhone не прогонялось: в слайсе нет ни жестов, ни хаптики, ни анимаций — прогон на устройстве обязателен для задач фичи `study`.

**Отклонения:** восемь, с причинами — `slices/01_foundation.md` §«Отклонения от плана». Существенных три: `HiveBoxes` как отдельный файл (иначе не выполняется деградация при отказе хранилища), `AppShell` вместо замыкания в `builder` (иначе зажим масштаба непроверяем без DI), `dependency_overrides` на `path_provider_foundation` (иначе не работает кодогенерация — `tech_stack.md`).

**Сгенерированное коммитится** (`injection.config.dart`, `app_router.gr.dart`, `l10n/generated/`): проверяющий должен запускать `flutter run` сразу после клона, а не выяснять, почему проект не компилируется без `build_runner`. Из анализа эти файлы исключены в `analysis_options.yaml`.

**Что осталось для следующих сессий:** кастомный переход колодой (`architecture.md` §9) объявляется вместе с колодой, в задаче фичи `home`; таблица «что отключается при reduce motion» применяется в задачах фич, `context.reduceMotion` для этого готов.
