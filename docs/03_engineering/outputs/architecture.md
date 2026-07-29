# Architecture

**Ревизия:** 2026-07-29. Заменяет редакцию от 2026-07-28 (модули `study_session`/`cards`/`progress`, состояние сессии в памяти). Причина — `docs/_core/decisions.md` 2026-07-29, БОЛЬШОЕ ИЗМЕНЕНИЕ.
**Критерий решений:** расширяемость без переписывания (`docs/_core/vision.md`). Ограничитель: абстракция без правдоподобной второй реализации не заводится.
**Стек:** `tech_stack.md`. **Поведение:** `01_product/outputs/product_spec.md`. **Имена сущностей:** `docs/_core/glossary.md`.

## Содержание

- [1. Карта верхнего уровня](#1-карта-верхнего-уровня)
- [2. Правила зависимостей](#2-правила-зависимостей)
- [3. Как модули делят состояние](#3-как-модули-делят-состояние)
- [4. Модуль vocabulary](#4-модуль-vocabulary)
- [5. Модули home и study](#5-модули-home-и-study)
- [6. core](#6-core)
- [7. Ошибки и Result](#7-ошибки-и-result)
- [8. DI](#8-di)
- [9. Роутинг и переход колодой](#9-роутинг-и-переход-колодой)
- [10. Локализация](#10-локализация)
- [11. Хранилище и сидирование](#11-хранилище-и-сидирование)
- [12. Тесты](#12-тесты)
- [13. Как добавить новую фичу](#13-как-добавить-новую-фичу)

---

## 1. Карта верхнего уровня

```
lib/
├── main.dart                  Hive → DI → runApp
├── core/
│   ├── app.dart               MaterialApp.router, тема, локализации
│   ├── di/                    get_it + injectable
│   ├── router/                AppRouter (auto_route)
│   ├── theme/                 AppTheme + шесть классов токенов + AppGesture
│   ├── error/                 Failure + Result<T>
│   ├── l10n/                  ARB + сгенерированные локализации
│   ├── storage/               HiveBoxes: pools + streak, отказ = null
│   ├── widget/                AppShell (зажим textScale) + AppBackground
│   └── extensions/            BuildContext: цвета, тени, тексты, reduceMotion
└── features/
    ├── vocabulary/            ЯДРО без UI: слова, пулы, прогресс, раунд, стрик
    ├── home/                  экран хоума: три числа + колода-вход
    └── study/                 экран раунда: карты, шарики, итог
```

`core` — инфраструктура приложения, не бизнес-логика. Правило про три правильных ответа не имеет права оказаться в `core`: оно живёт в `vocabulary/domain`.

## 2. Правила зависимостей

| Кто | Может импортировать | Не может |
|---|---|---|
| `<feature>/domain` | `core/error` | Flutter, Hive, другие фичи |
| `<feature>/application` | свой `domain`, `core/error` | `infrastructure`, Flutter |
| `<feature>/infrastructure` | свой `domain`, свой `application`, `core` | `presentation` любой фичи |
| `<feature>/presentation` | свой `domain`/`application`, `domain`/`application` чужой фичи, `core` | **любой `infrastructure`**, включая свой |
| `core` | — | всё в `features/` |

`home` и `study` зависят от `vocabulary/domain` и `vocabulary/application`, никогда от `vocabulary/infrastructure`. Подмена хранилища — правка одной регистрации в DI.

## 3. Как модули делят состояние

Два экрана смотрят на одни и те же пулы: `study` их меняет, `home` показывает. Оба обращаются к `vocabulary` через интерфейсы в `application`.

```
   ┌────────────────────┐              ┌─────────────────────┐
   │  StatisticsBloc    │              │     StudyBloc       │
   │  (features/home)   │              │  (features/study)   │
   └─────────┬──────────┘              └──────────┬──────────┘
             │ watchStats()                       │ startRound()
             │                                    │ submitAnswer()
             ▼                                    ▼
   ┌──────────────────────────────────────────────────────────┐
   │  WordPoolRepository · StreakRepository   (application)    │
   │  + use case StartRound · SubmitAnswer                     │
   └────────────────────────────┬─────────────────────────────┘
                                │
   ┌────────────────────────────▼─────────────────────────────┐
   │  HiveWordPoolRepository · HiveStreakRepository            │
   │  (infrastructure) — отдают Stream, пишут после ответа     │
   └──────────────────────────────────────────────────────────┘
```

**Почему через поток, а не через возврат на хоум с параметром.** Хоум должен показывать актуальные числа независимо от того, откуда пользователь пришёл. Поток из репозитория делает это без связи между модулями: `home` ничего не знает про `study`. Экран лидерборда или истории подпишется на тот же поток, не тронув существующее.

**Состояние текущего раунда живёт в `StudyBloc`** и никуда не сохраняется: ТЗ не требует возобновления раунда, а прогресс по словам и рекорд пишутся в хранилище после каждого ответа. Убитое посреди раунда приложение теряет только раунд.

**Текущий стрик живёт в `StreakRepository`, а не в блоке.** Рекорд персистится, текущий — в памяти реализации. Если держать текущий стрик в `StudyBloc`, он обнулялся бы при каждом выходе на хоум и возврате: блок пересоздаётся вместе с экраном. Стрик же по спеку считается по всем ответам, а не по одному визиту на экран.

## 4. Модуль vocabulary

```
features/vocabulary/
├── domain/
│   ├── entity/
│   │   ├── word/                  Word: слово + верный перевод
│   │   ├── study_card/            StudyCard: word + предложенный перевод + isTranslationCorrect
│   │   ├── word_progress/         WordProgress: wordId + correctCount (0..3)
│   │   ├── round/                 Round: список карт, позиция, ответы
│   │   ├── answer/                Answer: card + verdict + isCorrect + learnedWord (Word?)
│   │   └── vocabulary_stats/      VocabularyStats: learned, learning, bestStreak
│   ├── value_object/
│   │   ├── verdict/               Verdict: translationCorrect | translationFalse
│   │   ├── streak/                Streak: current + best, чистые переходы
│   │   └── word_pool/             WordPool: unseen | learning | learned
│   ├── helpers/
│   │   ├── learning_rules.dart    порог 3, прогресс не убывает, условие перехода
│   │   ├── round_builder.dart     добор до 10, перемешивание, сборка карт
│   │   └── translation_picker.dart выбор верного/ложного перевода при показе
│   └── error/vocabulary/          VocabularyFailure
├── application/
│   ├── repository/
│   │   ├── word_source_repository.dart   словарь; про ассет знает только реализация
│   │   ├── word_pool_repository.dart     три пула + прогресс, Stream
│   │   └── streak_repository.dart        рекорд, Stream
│   └── use_case/
│       ├── seed_vocabulary.dart   новые id словаря → пул unseen, идемпотентно
│       ├── start_round.dart       добор пула до 10 → сборка раунда
│       ├── restart_round.dart     пересборка того же состава по актуальному прогрессу, БЕЗ добора
│       └── submit_answer.dart     сверка суждения → прогресс → пулы → стрик
└── infrastructure/
    ├── dto/json/word/             WordJsonDto: fromJson + toEntity
    └── repository/
        ├── asset_word_source_repository.dart
        ├── hive_word_pool_repository.dart
        └── hive_streak_repository.dart
```

Папки `presentation` у модуля нет — удаляется `tool/prune_feature_skeleton.sh`.

**Чистые правила отдельно от оркестрации.** `learning_rules`, `round_builder` и `translation_picker` — чистые функции без зависимостей: их тесты не требуют ни фейков, ни асинхронности. Use-case'ы только связывают их с репозиториями. Это и есть причина, по которой домен здесь стоит отдельным модулем.

**Случайность инъектируется.** `round_builder` и `translation_picker` принимают `Random` параметром. Иначе тесты недетерминированы, а «50% ложных переводов» непроверяемо.

**Правило про use-case:** заводится там, где есть оркестрация. `submitAnswer` трогает прогресс слова, пулы и стрик — оправдан. Простое чтение блок делает через интерфейс репозитория напрямую.

## 5. Модули home и study

```
features/home/presentation/
├── controller/bloc/statistics/    StatisticsBloc — назван по тому, чем управляет, а не по экрану
└── view/
    ├── model/                    HomeStatsViewModel
    └── widget/
        ├── home_page.dart        роут-точка
        ├── home_content.dart     композиция
        ├── stats/                три числа с counter roll-up
        ├── deck/                 анимированная колода-кнопка «Начать изучение»
        └── states/               «всё изучено»
```

```
features/study/presentation/
├── controller/bloc/study/        StudyBloc + event/state/side_effect
└── view/
    ├── model/                    StudyCardViewModel · RoundResultViewModel
    └── widget/
        ├── study_page.dart       роут-точка
        ├── study_content.dart    листенеры side effect + композиция
        ├── card/                 карта, оверлей суждения, обёртка свайпера
        ├── progress_dots/        10 шариков
        ├── streak/               стрик и рекорд слева
        ├── feedback/             смайлик-алерт, конфетти
        └── states/               итог раунда
```

**Transformer'ы.** `StudyAnswerSubmitted` — `droppable()`: пока обрабатывается ответ, второй свайп игнорируется. `StudyRoundRestarted` — тоже `droppable()`.

### Кто сообщает «ответ верный» и «слово изучено»

Только `StudyBloc`. Путь факта — от домена к экрану, ни одного шага в обратную сторону:

1. **Домен решает.** `learning_rules` знает порог 3 и условие перехода в запомненные.
2. **Use-case `SubmitAnswer` возвращает результат** — `Answer` с полями `isCorrect` и `learnedWord` (`Word?`). Признак «слово изучено» приходит из домена готовым, а не вычисляется выше.
3. **`StudyBloc` превращает результат в состояние и в side effect.** Состояние — закрашенный шарик, позиция, стрик. Side effect — алерт.

```dart
final class StudyAnswerFeedbackEffect extends StudySideEffect {
  const StudyAnswerFeedbackEffect({
    required this.isCorrect,
    this.learnedWord,
    this.withConfetti = false,
  });
  final bool isCorrect;
  final Word? learnedWord;   // не null → в алерте текст «слово изучено»
  final bool withConfetti;   // только первое запоминание в серии подряд
}
```

**Один side effect, а не два.** Отдельные «ответ верный» и «слово изучено» выстрелили бы одновременно и дали два наложенных алерта. Один эффект с необязательным `learnedWord` — один алерт, обогащённый.

**`withConfetti` считает блок, а не домен.** Правило «конфетти только первому в серии» — политика обратной связи, а не правило обучения: домен обязан сообщать факт запоминания всегда. Блок держит в состоянии флаг `previousAnswerLearnedWord` и выставляет `withConfetti = learnedWord != null && !previousAnswerLearnedWord`. Флаг сбрасывается на старте раунда и на рестарте.

**`StatisticsBloc` про «слово изучено» не сообщает ничего.** Он только перерисовывает числа, пришедшие потоком. Соблазн определить факт изучения диффом потока («было 3 запомненных, стало 4») надо назвать и отвергнуть: дифф сработает и на старте приложения, и на любом пересчёте, и покажет конфетти там, где пользователь ничего не делал. Событие обязано исходить от того ответа, который его вызвал.

**`didLearnWord` не вычисляется в блоке** сравнением счётчиков — иначе правило «три правильных» протекает в presentation и оказывается в двух местах.

**Side effect'ы, а не флаги в состоянии:** смайлик-алерт, конфетти, хаптика. Флаг в состоянии пришлось бы сбрасывать, и он выстрелил бы повторно на любой перестройке.

**Прогресс слова в состоянии блока.** `StudyState` держит `Map<String, int> progressByWordId` — по нему рисуются 3 галочки на карте. Обновляется из результата `SubmitAnswer`, а не пересчитывается в виджете. Карта не читает репозиторий сама: иначе у каждой карты появился бы свой асинхронный источник.

**Почему рестарт — отдельный use-case, а не флаг у `StartRound`.** Рестарт обязан пересобрать тот же состав слов по **актуальному** прогрессу и при этом не добирать пул. Булев параметр `topUp: false` у `StartRound` работал бы, но требование «не добирать» держалось бы на честном слове вызывающего. Отдельный `RestartRound(wordIds)`, который физически не умеет трогать пулы, делает нарушение невозможным. Заодно снимается класс ошибок «рестарт съел десять новых слов».

**Хаптика на пороге** живёт в виджете жеста, а не в блоке: блок узнаёт об ответе только после отпускания, а отклик нужен в момент пересечения. Виджет отдаёт `onThresholdCrossed`, повторные пересечения дебаунсятся флагом внутри виджета.

**`flutter_card_swiper` изолирован в одном файле** — `card/swipe_card_stack.dart`. Пороги, наклон, оверлей и коллбэки наши. Замена свайпера не должна трогать блок.

## 6. core

| Папка | Содержимое |
|---|---|
| `di/` | `injection.dart` + `injection.config.dart`, `hive_module.dart` — `@module` для Hive-боксов |
| `router/` | `AppRouter`: маршруты хоума и изучения |
| `theme/` | `AppColors`, `AppShadows` (оба — `ThemeExtension`), `AppTypography`, `AppSpacing`, `AppRadii`, `AppDurations`, `AppGesture`, `AppTheme` |
| `error/` | `Failure` (sealed), `Result<T>` |
| `l10n/` | ARB + сгенерированное |
| `storage/` | `HiveBoxes` — три бокса, открытые до `runApp`; не открывшийся бокс равен `null` |
| `widget/` | `AppShell` — зажим `textScale` и фон, один раз над роутером; `AppBackground` — статичный градиент |
| `extensions/` | `context.colors`, `context.shadows`, `context.l10n`, `context.reduceMotion` |

**Сознательно нет:** обёртки над логгером, заготовки сетевого клиента, аналитики, фича-флагов.

**`context.text` не завёлся** *(слайс 01, 2026-07-29)*: типографика от цветовой схемы не зависит, читается как `AppTypography.wordPrimary` — статическая константа с видимым источником. Проброс через контекст только спрятал бы, откуда взялось значение. Material-слоты (`textTheme`) при этом заполнены нашими стилями, чтобы случайный `Text` без стиля попадал в токен, а не в дефолт Material.

## 7. Ошибки и Result

`Failure` — `abstract base class`, не `sealed`: фича заводит свои ошибки наследованием (`VocabularyFailure` и её `sealed` поддерево), а `base` продолжает запрещать `implements`, поэтому любая ошибка несёт `cause` и равенство. Исчерпывающий `switch` нужен по ошибкам фичи, а не по всем ошибкам приложения (`decisions.md` 2026-07-30).

```dart
sealed class Result<T> { const Result(); }
final class Ok<T>  extends Result<T> { const Ok(this.value);    final T value; }
final class Err<T> extends Result<T> { const Err(this.failure); final Failure failure; }
```

- Репозитории возвращают `Result`, исключения наружу не выпускают.
- Блоки разбирают `switch` — компилятор требует обе ветки.
- В `infrastructure` исключения ловятся у границы и превращаются в `Failure`.

**Деградация без падений:** ошибка чтения пулов → пулы пустые, слова из ассета; ошибка чтения рекорда → ноль; ошибка записи → `log` и продолжение. Пользователю ошибки хранилища не показываются: `product_spec.md` §9.

## 8. DI

- `get_it` + `injectable`, генерация через `build_runner`.
- Репозитории — `@LazySingleton(as: Interface)`, use-case'ы и блоки — `@injectable`.
- Открытие Hive-боксов — `@module` + `@preResolve`, то есть внутри `configureDependencies()`, до первого кадра. Репозиторий инжектит `HiveBoxes` и получает уже открытые боксы — или `null`, если диск отказал; ждать открытия ему не приходится никогда.
- Тесты контейнер не поднимают: зависимости идут в конструктор напрямую.

## 9. Роутинг и переход колодой

Два маршрута: `HomeRoute` (начальный) и `StudyRoute`. Вкладок нет — bottom nav отменён.

Переход с хоума — часть анимации колоды: стопка поднимается и **продолжается** в карту раунда через `Hero`. Кастомный `PageRouteBuilder` внутри `auto_route` с прозрачным фоном, чтобы подъём и переход читались как одно движение, а не как два.

Если анимация окажется дороже отведённого времени, деградация задокументирована: обычный переход `auto_route` плюс подъём колоды на месте. Первое, что режется по `product_spec.md` §1 после конфетти.

## 10. Локализация

- `flutter_localizations` + ARB, генерация `flutter gen-l10n` — **без** `build_runner`.
- Локаль `ru`, второй язык = один ARB-файл.
- Доступ через `context.l10n`. Ни одной строки интерфейса в виджетах — правило приёмки UI-слайсов.
- Конфигурация — `l10n.yaml` в корне, вывод в `lib/core/l10n/generated/`, исключён из анализа в `analysis_options.yaml`.

## 11. Хранилище и сидирование

**Ревизия 2026-07-30:** словарь в Hive не копируется, `seed_version` отменён (`docs/_core/decisions.md`).

```
assets/data/words.json ──▶ WordJsonDto.fromJson ──▶ Word (domain), кэш в памяти
                                    │
                                    └─ SeedVocabulary: id, которых нет ни в одном пуле ──▶ pools/unseen
```

| Бокс | Ключ | Значение |
|---|---|---|
| `pools` | `unseen` / `learning` / `learned` | `List<String>` — идентификаторы слов |
| `pools` | `progress` | `Map<String, int>` — счётчик правильных по слову |
| `streak` | `best` | `int` |

- Записи по пулам, прогрессу и рекорду — после каждого ответа. Процесс могут убить в любой момент.
- Пулы хранятся идентификаторами, не копиями слов: иначе правка словаря разошлась бы с прогрессом.
- `WordJsonDto` — единственное место, знающее форму JSON.
- Сидирование идемпотентно по составу идентификаторов и вызывается на каждом запуске.
- `TypeAdapter` не используется: `hive_generator` несовместим с `auto_route_generator`, см. `tech_stack.md`.

## 12. Тесты

`test/` зеркалит `lib/`. Обязательный минимум — чистые правила и use-case'ы:

| Что | Чем |
|---|---|
| Правильность ответа: 4 комбинации суждения и истины | `flutter_test` |
| Прогресс слова: растёт на верном, не убывает на ошибке, переход на третьем | `flutter_test` |
| Стрик: +1 / обнуление / рекорд не убывает | `flutter_test` |
| Добор пула до 10, включая исчерпание неизученных | `flutter_test` |
| Состав раунда: 10 карт, слова не повторяются | `flutter_test` |
| Выбор перевода: доля ложных при фиксированном `Random` | `flutter_test` |
| Ответ по запомненному слову: пулы не меняются, стрик меняется | `flutter_test` |
| `submitAnswer`: прогресс + пулы + стрик одной операцией | `flutter_test` + ручные фейки |
| Блоки: последовательности состояний на ответ, конец раунда, рестарт | `bloc_test` |
| Виджеты: шарики, итог раунда, оверлей | `flutter_test` — по остаточному времени |

Фейки репозиториев пишутся руками в `test/`, моки-пакеты не используются.

## 13. Как добавить новую фичу

1. Спек в `01_product`, контракт в `FEATURE.md`, экраны в `02_design`, задачи в `TASKS.md` рядом с контрактом.
2. `scaffold_feature.sh lib/features <name>` → слои → `prune_feature_skeleton.sh`.
3. Нужны чужие данные — подписаться на существующий репозиторий из `application` чужой фичи. Ни одного файла в чужой фиче не правится.
4. Маршрут — одна запись в `AppRouter`.
5. Регистрации — аннотации плюс `build_runner`.
6. Тексты — ARB, размеры и цвета — токены.
7. `FEATURE.md` финальным шагом.
