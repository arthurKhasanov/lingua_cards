# Slice 01 — Foundation

**Статус:** закрыт 2026-07-29. Отклонения — в конце файла.
**Зачем:** без темы, DI, роутера и l10n ни одна фича не собирается и не запускается на устройстве. Слайс не содержит ни одного продуктового правила — всё, что он делает, это переносит числа из `D/design_tokens.md` в код один в один и поднимает каркас приложения.
**Единица работы:** это работа **вне фич**, поэтому слайс, а не `TASKS.md` (`00_README.md`).

## Спеки

Открывать только это:

- `D/design_tokens.md` — все значения, §1–§9. Источник каждого числа
- `DH` (`02_design/handoffs/TO_engineering.md`) — привязка токенов к именам классов, «что важно не потерять»
- `outputs/architecture.md` §6 (`core`), §7 (`Result`), §8 (DI), §9 (роутинг), §10 (l10n), §11 (хранилище)
- `P/content.md` — раздел «Ключи ARB и строки». Все строки ARB заводятся сразу, включая те, что использует ещё не собранный экран
- `outputs/tech_stack.md` §«Ограничения версий» — перед любой правкой `pubspec.yaml`

## Раскладка

Дерево решено, изобретать не нужно:

```
lib/
├── main.dart                       Hive.initFlutter → боксы → DI → runApp
├── core/
│   ├── app.dart                    MaterialApp.router: темы, локали, зажим textScale
│   ├── theme/
│   │   ├── app_colors.dart         ThemeExtension, 15 токенов × light/dark
│   │   ├── app_shadows.dart        ThemeExtension, 4 токена × light/dark
│   │   ├── app_typography.dart     8 стилей + textScaleClamp + границы автоуменьшения
│   │   ├── app_spacing.dart        xs…xxxl + производные
│   │   ├── app_radii.dart          5 радиусов
│   │   ├── app_durations.dart      длительность + кривая одной парой
│   │   ├── app_gesture.dart        пороги свайпа, наклон, оверлей, знаки суждения
│   │   ├── app_theme.dart          ThemeData.light / ThemeData.dark
│   │   └── _barrel.dart
│   ├── error/
│   │   ├── failure.dart            sealed Failure
│   │   ├── result.dart             sealed Result<T> · Ok · Err
│   │   └── _barrel.dart
│   ├── di/
│   │   ├── injection.dart          configureDependencies()
│   │   ├── hive_module.dart        @module: три бокса, @preResolve
│   │   └── injection.config.dart   сгенерировано
│   ├── router/
│   │   ├── app_router.dart         HomeRoute (initial) · StudyRoute
│   │   └── app_router.gr.dart      сгенерировано
│   ├── l10n/
│   │   ├── app_ru.arb              все ключи из P/content.md
│   │   └── generated/              flutter gen-l10n, вне линтера
│   ├── extensions/
│   │   ├── build_context_x.dart    colors · shadows · text · l10n · reduceMotion
│   │   └── _barrel.dart
│   └── widget/
│       └── app_background.dart     статичный градиент, общий для обоих экранов
```

`l10n.yaml` в корне проекта. `pubspec.yaml`: `flutter_localizations` + `intl`, `generate: true`.

## Шаги

Порядок снизу вверх: сначала то, у чего нет зависимостей.

1. **`pubspec.yaml` + `l10n.yaml`.** Добавить `flutter_localizations`, `intl`, `generate: true`. Версии `intl` не поднимать выше того, что тянет SDK (`tech_stack.md`). Исключить сгенерированные локализации из анализа.
2. **`core/error/`.** `Failure` (sealed) + `Result<T>` по `architecture.md` §7, дословно. Ветки `Failure`: `StorageFailure`, `AssetFailure`, `UnexpectedFailure` — больше источников ошибок в приложении без сети нет.
3. **`core/theme/`, шесть файлов токенов.** Значения — только из `D/design_tokens.md`, имена — буква в букву из `DH`. `AppColors` и `AppShadows` зависят от схемы → `ThemeExtension` с `light`/`dark`. Остальные четыре от схемы не зависят → классы со статическими константами и приватным конструктором.
4. **`app_theme.dart`.** `ThemeData` для обеих схем: `typography: Typography.material2021(platform: TargetPlatform.iOS)` — иначе на iOS подставится Roboto; `extensions: [AppColors.light/dark, AppShadows.light/dark]`; `scaffoldBackgroundColor` прозрачный (фон даёт `AppBackground`).
5. **`core/l10n/`.** `app_ru.arb` со **всеми** ключами из `P/content.md`, включая плейсхолдеры (`studyBestStreakShort`, `roundResultScore`, `roundResultAccuracy`). Строки не сочинять и не править. `flutter gen-l10n`.
6. **`core/extensions/build_context_x.dart`.** `context.colors` и `context.shadows` — через `Theme.of(context).extension<…>()!`; `context.l10n`; `context.reduceMotion` — над `MediaQuery.disableAnimationsOf`. Обещанного в `architecture.md` §6 `context.text` **нет**: типографика от схемы не зависит и берётся статикой `AppTypography.wordPrimary`, лишний проброс через контекст только прячет источник значения. Расхождение с `architecture.md` зафиксировать там же.
7. **`core/widget/app_background.dart`.** `LinearGradient` `topLeft → bottomRight`, два стопа из `AppColors`. Statless, без анимации — правило 2 токенов. Виджет обязан быть один для обоих экранов, чтобы переход его не пересоздавал.
8. **`core/di/`.** `hive_module.dart`: `@module` + `@preResolve` на открытие боксов `words`, `pools`, `streak`, named-инстансы по имени бокса. `injection.dart`: `@InjectableInit`, `configureDependencies()` асинхронный. Прогнать `build_runner`.
9. **`core/router/app_router.dart`.** Два маршрута: `HomeRoute` initial, `StudyRoute`. Кастомный переход колодой (`architecture.md` §9) в этом слайсе **не делается** — здесь только объявление маршрутов; переход собирается задачей фичи `home`, когда появится колода.
10. **Роут-точки-заглушки** `home_page.dart` и `study_page.dart` (`features/<name>/presentation/view/widget/`) — по 12 строк: `AppBackground` + название экрана, с `// TODO(feature): наполнение по TASKS.md`. **Осознанное отступление** от «код фичи только после её `TASKS.md`»: без стартовой страницы фундамент невозможно запустить и, значит, невозможно проверить. Это вариант 2 из «Сборки вперёд зависимостей» (`00_README.md`) — пустое состояние вместо данных. Заменяются первой же задачей соответствующей фичи; запись в `decisions.md`.
11. **`core/app.dart`.** `MaterialApp.router`: `theme`/`darkTheme`/`themeMode: system`, `localizationsDelegates`, `supportedLocales: [Locale('ru')]`, `routerConfig`. `builder` — **один** зажим масштаба текста на всё приложение: `MediaQuery.withClampedTextScaling(maxScaleFactor: AppTypography.textScaleClamp)`. По виджетам не размазывать (`DH` задача 2).
12. **`main.dart`.** `WidgetsFlutterBinding.ensureInitialized()` → `Hive.initFlutter()` → `configureDependencies()` → `runApp`. Падение инициализации хранилища приложение не роняет: боксы открываются в try, при ошибке регистрируются пустые — деградация по `architecture.md` §7.
13. **Тесты.** Два, оба про фундамент, а не про продукт: масштаб текста зажимается на 1.3 при системном 2.0; `ThemeData` обеих схем содержит оба `ThemeExtension` и iOS-типографику.

## Приёмка

- [x] Ни одного числа и цвета в коде вне `core/theme/`; имена токенов совпадают с `D/design_tokens.md` буква в букву
- [x] `AppDurations` отдаёт длительность **и кривую** одним значением (`AppMotion`); `cardSnapBack` — `SpringDescription`, не `Curve`
- [x] Числа в токенах, помеченные табличными (`displayNumber`, «N из 10» = `titleLarge`), несут `FontFeature.tabularFigures()`; для стрика — `AppTypography.tabular()`, потому что стиль стрика выбирает экран изучения
- [x] `Typography.material2021(platform: TargetPlatform.iOS)` задана в обеих схемах, проверено тестом
- [x] `app_ru.arb` содержит все 14 ключей из `P/content.md`; удалённых `studyVerdictTrue`/`studyVerdictFalse` в нём нет
- [x] Масштаб текста зажат один раз — в `AppShell`, значение `AppTypography.textScaleClamp`, проверено тестом на 2.0 и на 1.15
- [x] `context.reduceMotion` есть и читает `MediaQuery.disableAnimationsOf`
- [x] Градиент один виджет, статичен, `topLeft → bottomRight`, два стопа, смонтирован выше роутера
- [x] Три бокса Hive открыты до `runApp` (`@preResolve`); отказ любого из них даёт `null`, а не исключение
- [x] Два маршрута, `HomeRoute` начальный; заглушки помечены `TODO(feature …)`
- [x] `flutter analyze` — «No issues found», `flutter test` — 8 тестов зелёные

## Проверка

1. `flutter analyze` · `flutter test`
2. `flutter run -d 00008130-000259C936E3803A` — приложение стартует на HomeRoute, фон градиентный
3. Переключить системную тему на устройстве — цвета меняются без перезапуска
4. Настройки → размер текста на максимум: подписи растут, но не более чем в 1.3 раза
5. Убить приложение и запустить снова — Hive открывается, стартап не падает

## Отклонения от плана (по факту сборки, 2026-07-29)

| Что | Почему |
|---|---|
| Появился `core/storage/hive_boxes.dart`, которого не было в раскладке | Требование «отказ хранилища не роняет приложение» нельзя выполнить в `@module`: `Future<Box>` либо разрешается, либо бросает. `HiveBoxes` открывает три бокса по отдельности, ловит исключение на каждом и отдаёт `null` — деградация решена один раз и в одном месте вместо каждого репозитория |
| Появился `core/widget/app_shell.dart` | Обёртка жила замыканием в `MaterialApp.builder`, и зажим масштаба нельзя было проверить, не поднимая DI-контейнер, — а тесты контейнер не поднимают (`architecture.md` §8). Именованный виджет тестируется напрямую |
| `context.text` не завёлся, хотя обещан в `architecture.md` §6 | Типографика от схемы не зависит: `AppTypography.wordPrimary` — статическая константа, чей источник виден в точке вызова. Проброс через контекст прятал бы источник. `architecture.md` §6 поправлен |
| `AppShadows` получил `clayHighlight`, `clayHighlightWidth` и `glassBlurSigma` | В `D/design_tokens.md` §5 они есть, но без имён токенов. Положены в тени, а не в цвета: иначе счёт «15 цветовых токенов» разошёлся бы с дизайном |
| `AppSpacing` получил размеры индикаторов из §8 (`pipSize`, `tickSize`, `pipGap`, `tickGap`, `tickGlyphSize`, ширины контуров) | Это размеры, и им место в шкале, а не в отдельном классе на пять чисел |
| `AppGesture` получил `verdictSignFadedOpacity` и функцию `tension()` | Значение 0.12 в §9 названо словами, а не токеном. `tension()` — тот самый единый `t`: если его не сделать одной функцией, три места посчитают его по-разному, и §7.2 спека сломается незаметно |
| `dependency_overrides: path_provider_foundation: 2.4.1` | Четвёртый конфликт версий, вскрыт здесь: `objective_c` с нативным build hook ломает компиляцию build-скрипта `build_runner`. Подробности и симптомы — `outputs/tech_stack.md` §«Ограничения версий» |
| Роут-точки-заглушки `home_page.dart` / `study_page.dart` созданы до `TASKS.md` своих фич | Осознанное отступление, шаг 10. Без стартовой страницы слайс невозможно запустить и проверить. Записано в `docs/_core/decisions.md` |

## Вне скоупа

- Любое продуктовое правило: пулы, прогресс, раунд, стрик — фича `vocabulary`
- Реализация анимаций из §6 токенов: слайс заводит значения, движение собирают задачи фич
- Кастомный переход колодой и `Hero` — задача фичи `home`
- Наполнение экранов, view-model'и, блоки — `TASKS.md` фич
- Иконка приложения, splash, CI, `integration_test` — `decisions_current.md` §5
- Второй язык интерфейса: инфраструктура l10n есть, локаль одна
