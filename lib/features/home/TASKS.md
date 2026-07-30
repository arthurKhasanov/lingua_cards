# Home — tasks

**Feature contract:** `./FEATURE.md` · **Updated:** 2026-07-30
**Order:** сверху вниз. T1 живёт в чужой фиче и блокирует всё остальное; дальше блок → view-model → композиция → виджеты → переход.
**Токены:** каждое число — из `docs/02_design/outputs/design_tokens.md` через классы `core/theme`. Магическое число в виджете = замечание на ревью.
**Раскладка и состояния:** `docs/02_design/outputs/screens.md` §1. **Строки:** только ключи ARB из `content.md`, ни одного литерала.
**Данные:** фича `vocabulary` собрана (`shipped`), фейки не нужны — блок работает против реальных репозиториев.

## Расхождение, которое надо закрыть до кода

`FEATURE.md` §«Как работает» обещает `WordPoolRepository.watchStats()` и `StreakRepository.watchBest()`. В собранном `vocabulary` таких методов нет: `WordPoolRepository.watch()` отдаёт `PoolsSnapshot` (пулы + прогресс), `StreakRepository.watch()` — `Streak`. Превратить их в три числа — это `learned.length`, `countInProgress(progress)` и `best`, то есть **арифметика, которую правило 7 запрещает держать на экране**. Поэтому счёт уезжает в `vocabulary` отдельным use-case'ом (T1), а не в блок хоума.

## Ready

- [x] **T1 — Use-case `WatchStats` в `vocabulary`** — плюс `VocabularyStats.total`: иначе «всё изучено» считалось бы сравнением с литералом 50
  - Files: `lib/features/vocabulary/application/use_case/watch_stats.dart`, его барел, `lib/features/vocabulary/FEATURE.md` (файловая карта + changelog)
  - Honors: `home/FEATURE.md` правила 1, 2, 7; `vocabulary/FEATURE.md` правило 10
  - Как: комбинирует `WordPoolRepository.watch()` и `StreakRepository.watch()` в `Stream<VocabularyStats>`; `learning` считается `LearningRules.countInProgress`. Первое значение отдаётся сразу из `read()` обоих репозиториев — поток эмитит только на запись, а хоум обязан показать числа при открытии, а не после первого ответа
  - Acceptance: `learning` — число слов с прогрессом 1..2, **не** размер пула `learning` (тест на расхождение: пул из 3, прогрессы `{a:0,b:1,c:2}` → `learning == 2`); отказ обоих репозиториев даёт `VocabularyStats.empty()`, а не ошибку; поток отдаёт новое значение после `save()` в пулах
  - Verify: `flutter test test/features/vocabulary/application/use_case/watch_stats_test.dart`

- [x] **T2 — Скаффолд фичи и `StatisticsBloc`** — 6 тестов `bloc_test`, включая «второй Started не открывает вторую подписку»
  - Files: `presentation/controller/bloc/statistics/statistics_bloc.dart` + части `_event`, `_state`; барели
  - Honors: правила 1, 7, 8
  - Как: сначала скилл `feature-structure-clean-code-builder`, затем `scaffold_feature.sh lib/features home`. `Bloc`, не `Cubit`. `sealed StatisticsEvent extends Equatable`: `StatisticsStarted`. `sealed StatisticsState`: `StatisticsInitial` / `StatisticsLoaded` / `StatisticsAllLearned`, общие данные — в базовом классе. Подписка — `emit.forEach` внутри `on<StatisticsStarted>` с `transformer: droppable()`: повторный `Started` при повторном заходе на экран не должен открывать вторую подписку
  - Acceptance: `StatisticsAllLearned` эмитится, когда `learned` равно размеру словаря — **признак приходит из состояния данных, а не считается сравнением с литералом 50**; факт «слово изучено» блок не выводит диффом потока (правило 8), и в блоке нет ни одного `previous`-поля
  - Verify: `bloc_test` — последовательность `Initial → Loaded`, затем новое значение потока даёт второй `Loaded`; на 50 запомненных — `AllLearned`

- [x] **T3 — `HomeStatsViewModel`** — плюс `HomeStatKind`: конфиг чипа вместо прокидывания числа
  - Files: `presentation/view/model/home_stats_view_model.dart`
  - Honors: правила 3, 7
  - Как: превращает `VocabularyStats` в то, что рисуют чипы: три пары «число + ключ подписи» и флаг `isFirstRun` (все три нуля). Форматирование — здесь, арифметики нет
  - Acceptance: нули на первом запуске **показываются** как `0`, не прячутся и не заменяются прочерком; `isFirstRun` истинен только когда нулевые все три числа
  - Verify: `flutter test` — юнит-тест на маппинг, включая `VocabularyStats.empty()`

- [x] **T4 — Роут-точка и композиция** — отклонение: `Expanded(Center(...))` вместо двух `Spacer`
  - Files: `presentation/view/widget/home_page.dart` (заменяет заглушку слайса 01), `home_content.dart`
  - Honors: правила 1, 4
  - Как: `home_page.dart` — только `BlocProvider` из `getIt` плюс стартовое событие; `home_content.dart` — только композиция: ряд чипов, `Spacer`, колода или состояние, `Spacer`. Ни `Widget _buildXxx()`, ни данных из стейта в конструкторах детей
  - Acceptance: `TODO(feature home)` из слайса 01 снят; заголовка у экрана нет (`screens.md` §1); вертикальные отступы — токенами
  - Verify: `flutter analyze` + запуск на симуляторе

- [x] **T5 — Три чипа статистики с counter roll-up** — отклонение: `IntrinsicHeight` у ряда
  - Files: `presentation/view/widget/stats/home_stats_row.dart`, `home_stat_chip.dart`, `rolling_number.dart`
  - Honors: правила 3, 4, 5
  - Как: у каждого чипа **свой** `BlocSelector` — через конструктор идёт только конфиг (какой из трёх), не число. `rolling_number.dart` — `TweenAnimationBuilder` от 0 до значения за `counterRollUp`; при `context.reduceMotion` число сразу конечное. Чипы — `surfaceGlass` + блюр `glassBlurSigma` + `shadowChip`, равная ширина, промежуток `md`
  - Acceptance: roll-up проигрывается при каждом появлении экрана, включая возврат с раунда (правило 4); на первом запуске не запускается — отсчитывать нечего (`screens.md` §1.3); числа табличные, вёрстка не дёргается
  - Verify: виджет-тест на три числа + тест с `disableAnimations: true`, где значение конечное на первом кадре

- [x] **T6 — Колода-вход** — отклонения: `scaleX` вместо `scale`, контур `border` у нижних слоёв, навигация через `onOpen`
  - Files: `presentation/view/widget/deck/home_deck.dart`, `deck_card_layer.dart`
  - Honors: правило 6; `screens.md` §1.2
  - Как: три слоя, смещения/scale/opacity — из таблицы `screens.md` §1.2, пропорция верхней карты `cardAspectRatio` (та же, что у карты изучения, иначе подъём не читается как продолжение). Надпись `homeStartButton` стилем `button` цветом `primary`. Нажатие — `pressScale` за `pressFeedback`. Область нажатия — вся верхняя карта
  - Acceptance: тап ведёт на `StudyRoute`; повторные быстрые тапы игнорируются, пока идёт переход (краевой случай контракта); слоёв ровно три
  - Verify: виджет-тест на один переход при двух тапах подряд + прогон на симуляторе

- [x] **T7 — Состояния «первый запуск» и «всё изучено»** — как запланировано
  - Files: `presentation/view/widget/states/home_first_run_hint.dart`, `home_all_learned_panel.dart`
  - Honors: правила 3, 6; `screens.md` §1.3
  - Как: подсказка `homeFirstRunHint` между числами и колодой, `body` / `textSecondary`, по центру. Панель «всё изучено» — `surface` + `radiusCard`, `homeAllLearnedTitle` + `homeAllLearnedBody`; **колоды в этом состоянии нет вообще**, а не неактивная кнопка: предлагать то, чего сделать нельзя, хуже, чем не предлагать
  - Acceptance: в состоянии «всё изучено» колода отсутствует в дереве; числа остаются видны; в обоих состояниях ни одного литерала-строки
  - Verify: виджет-тест на оба состояния

- [x] **T8 — Переход колодой** — частично: `CustomRoute` с подъёмом и кроссфейдом при reduce motion собран; `Hero` пока без пары, тап на симуляторе не проверялся
  - Files: `lib/core/router/app_router.dart`, `deck/home_deck.dart`, `lib/features/study/presentation/view/widget/study_page.dart`
  - Honors: правило 6 `home/FEATURE.md`, `architecture.md` §9, `screens.md` §1.2
  - Как: `CustomRoute` с прозрачным фоном; стопка уезжает вверх за край за `deckLift`, экран изучения въезжает под ней. Общий фон неподвижен — он живёт в `AppShell` выше роутера, поэтому его перехода не видно. `Hero` продолжает верхнюю карту в карту раунда. При `reduceMotion` — кроссфейд `deckLiftReduced`
  - Acceptance: подъём и переход читаются как **одно** движение, а не «анимация, потом навигация»; фон при переходе не мигает и не пересоздаётся
  - Verify: прогон на симуляторе; если анимация окажется дороже отведённого времени — деградация задокументирована (`architecture.md` §9): обычный переход плюс подъём на месте, и это записывается сюда как отклонение
  - Note: `Hero` в карту раунда потребует, чтобы карта изучения появилась. Пока `study` — заглушка, задача закрывается частично: подъём и переход да, `Hero` — после первой задачи `study`. Это единственная задача хоума, которая ждёт чужую фичу

## Blocked

- [ ] **T8, часть `Hero` и визуальная проверка перехода** → ждёт первую задачу `lib/features/study/TASKS.md`. `Hero` с тегом `HomeDeck.heroTag` объявлен на верхней карте, но пары у него нет, пока `study` — заглушка: одинокий `Hero` не делает ничего и не мешает. Тап по колоде на симуляторе **не проверялся** — агент не может нажать по экрану симулятора; проверять вместе с первым экраном изучения

## Done

Пока ничего.

## Deviations worth remembering

- 2026-07-30 — **`scale` у слоёв колоды применяется только по горизонтали (`scaleX`).** При равномерном масштабировании карта высотой 447 pt теряет ~9 pt высоты на 4% масштаба — больше, чем 8 pt, на которые она сдвинута вниз, и стопка складывается в одну карту. Таблица `screens.md` §1.2 описывает стопку, которая выглядывает снизу; `scaleX` — то, что делает её такой при любом размере карты.
- 2026-07-30 — **нижние слои колоды получили контур `border`.** Без него стопки не видно в светлой теме вовсе: `surfaceAlt` при opacity 0.45 поверх тёплого градиента даёт ровно цвет градиента. Токен декоративного разделителя — ровно для этого; новых чисел не добавлено. Вскрыто прогоном на симуляторе, не чтением кода.
- 2026-07-30 — **`HomeDeck` принимает `onOpen`, а не пушит маршрут сам.** Навигация — дело композиции, а колбэк делает проверяемым требование «второй тап игнорируется, пока идёт переход» без роутера в тесте.
- 2026-07-30 — **ряд чипов обёрнут в `IntrinsicHeight`.** «Лучший стрик» переносится на две строки, остальные подписи — нет; без этого чипы разной высоты, а `stretch` внутри `Column` просит бесконечную высоту и падает. Тоже вскрыто прогоном.
- 2026-07-30 — **колода живёт в `Expanded(Center(...))`, а не между двумя `Spacer`.** Так она сохраняет пропорцию 3:4, но подбирает размер по остатку высоты: на SE сужается, вместо того чтобы выдавливать числа за экран.
- 2026-07-30 — контракт обещал `watchStats()` / `watchBest()` на репозиториях; вместо них завёден use-case `WatchStats` в `vocabulary`. Считать три числа в блоке хоума запрещает правило 7 самого контракта, а расширять интерфейс репозитория производной величиной значит смешать хранилище с вычислением.

## Founder tasks

- [ ] Ничего до T8: подъём колоды проверяется на симуляторе. На физическом iPhone обязателен прогон задач фичи `study` — там жесты и хаптика
