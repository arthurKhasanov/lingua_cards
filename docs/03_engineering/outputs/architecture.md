# Architecture

**Дата:** 2026-07-28
**Критерий решений:** расширяемость без переписывания (`docs/_core/vision.md`). Ограничитель: абстракция без правдоподобной второй реализации не заводится.
**Стек:** `03_engineering/outputs/tech_stack.md`. **Поведение:** `01_product/outputs/product_spec.md`. **Имена сущностей:** `docs/_core/glossary.md`.

## Содержание

- [1. Карта верхнего уровня](#1-карта-верхнего-уровня)
- [2. Правила зависимостей](#2-правила-зависимостей)
- [3. Где живёт состояние сессии](#3-где-живёт-состояние-сессии)
- [4. Модуль study_session](#4-модуль-study_session)
- [5. Модули cards и progress](#5-модули-cards-и-progress)
- [6. core](#6-core)
- [7. Ошибки и Result](#7-ошибки-и-result)
- [8. DI](#8-di)
- [9. Роутинг](#9-роутинг)
- [10. Локализация](#10-локализация)
- [11. Данные: JSON → Hive](#11-данные-json--hive)
- [12. Тесты](#12-тесты)
- [13. Как добавить новую фичу](#13-как-добавить-новую-фичу)

---

## 1. Карта верхнего уровня

```
lib/
├── main.dart                  инициализация Hive → DI → runApp
├── core/
│   ├── app.dart               MaterialApp.router, тема, локализации
│   ├── di/                    инициализация get_it + injectable
│   ├── router/                AppRouter (auto_route)
│   ├── theme/                 AppTheme + токены (цвет, типографика, spacing, длительности)
│   ├── error/                 Failure + Result<T>
│   ├── l10n/                  ARB и сгенерированные локализации
│   └── extensions/            BuildContext: доступ к теме, токенам, текстам
└── features/
    ├── study_session/         ЯДРО, без UI: сущности, правила, репозитории
    ├── cards/                 экран карточек
    └── progress/              экран прогресса
```

`core` — инфраструктура приложения, не бизнес-логика. Как только в `core` захочется положить правило про стрик — это ошибка, правило живёт в `study_session/domain`.

## 2. Правила зависимостей

| Кто | Может импортировать | Не может |
|---|---|---|
| `<feature>/domain` | ничего, кроме `core/error` | Flutter, Hive, другие фичи |
| `<feature>/application` | свой `domain`, `core/error` | `infrastructure`, Flutter |
| `<feature>/infrastructure` | свой `domain`, свой `application`, `core` | `presentation` любой фичи |
| `<feature>/presentation` | свой `domain` и `application`, `domain`/`application` чужой фичи, `core` | **любой `infrastructure`**, включая свой |
| `core` | ничего из `features/` | всё в `features/` |

Ключевое следствие: `cards` и `progress` зависят от `study_session/domain` и `study_session/application`, но **никогда** от `study_session/infrastructure`. Подмена реализации репозитория — правка одной регистрации в DI, экраны об этом не знают.

Импорт между слоями — через `_barrel.dart` слоя.

## 3. Где живёт состояние сессии

Главное архитектурное решение проекта. Два экрана считают числа по одним и тем же ответам: стрик виден на карточках, статистика — на прогрессе.

**Решение:** состояние сессии живёт в `study_session`, за интерфейсом `StudySessionRepository`, реализация — in-memory. Оба блока подписаны на его поток.

```
        ┌──────────────────────┐        ┌────────────────────────┐
        │   CardsBloc          │        │   ProgressBloc         │
        │  (features/cards)    │        │ (features/progress)    │
        └──────────┬───────────┘        └───────────┬────────────┘
                   │  watch() / submitAnswer()      │  watch()
                   ▼                                ▼
        ┌───────────────────────────────────────────────────────┐
        │  StudySessionRepository        (application, интерфейс)│
        └───────────────────────────┬───────────────────────────┘
                                    │
        ┌───────────────────────────▼───────────────────────────┐
        │  InMemoryStudySessionRepository   (infrastructure)     │
        │  держит StudySession, отдаёт Stream<StudySession>      │
        └───────────────────────────────────────────────────────┘
```

**Почему не одним блоком над обеими вкладками.** Тогда `cards` и `progress` перестали бы быть независимыми модулями: любой новый экран, которому нужна статистика, тянул бы за собой блок карточек. Репозиторий с потоком даёт ту же общую истину, но без связи между экранами.

**Почему не два независимых блока со своими копиями.** Две копии одного счётчика расходятся — это вопрос времени, а не вероятности.

**Проверка на расширяемость.** Появится экран истории или лидерборд — он подписывается на тот же поток, ничего не меняя в существующих. Появится синхронизация с сервером — меняется реализация репозитория.

## 4. Модуль study_session

```
features/study_session/
├── domain/
│   ├── entity/
│   │   ├── card/                 Card: word, translation, isTranslationCorrect
│   │   ├── deck/                 Deck: список карточек, текущая позиция, остаток
│   │   ├── answer/               Answer: card, verdict, isCorrect
│   │   ├── study_session/        StudySession: deck + сессионная статистика
│   │   └── all_time_stats/       AllTimeStats: рекорд, суммы верных/неверных
│   ├── value_object/
│   │   ├── verdict/              Verdict: correct | incorrect (суждение пользователя)
│   │   └── streak/               Streak: current, best; чистые переходы
│   ├── helpers/
│   │   ├── round_reset_policy.dart   sealed: DeckOnlyReset | FullReset
│   │   └── accuracy.dart             точность, прочерк при нуле ответов
│   └── error/study_session/      StudySessionFailure
├── application/
│   ├── repository/
│   │   ├── deck_repository.dart          загрузка колоды
│   │   ├── study_session_repository.dart состояние сессии + Stream
│   │   └── all_time_stats_repository.dart чтение и запись за всё время
│   └── use_case/
│       ├── submit_answer.dart     сверяет суждение с истиной, двигает сессию, пишет статистику
│       └── start_round.dart       грузит колоду, тасует, применяет политику сброса
└── infrastructure/
    ├── dto/json/card/            CardJsonDto: fromJson + toEntity
    └── repository/
        ├── deck_repository_impl.dart            Hive + сидирование из ассета
        ├── in_memory_study_session_repository.dart
        └── hive_all_time_stats_repository.dart
```

Папки `presentation` у модуля нет — она удаляется `tool/prune_feature_skeleton.sh`.

**Правило про use-case:** заводится там, где есть оркестрация нескольких репозиториев или доменных правил. `submitAnswer` трогает сессию и статистику за всё время сразу — use-case оправдан. Простое чтение блок делает через интерфейс репозитория напрямую: пробрасывающий use-case из одной строки — это шум, а не слой.

**Политика сброса** — `sealed class RoundResetPolicy` с двумя реализациями. Сейчас в DI зарегистрирована `DeckOnlyReset`. Ответ автора ТЗ (`product_spec.md` §8.2) меняет одну строку регистрации, а не код блока. Это прямое требование хендоффа.

## 5. Модули cards и progress

```
features/cards/presentation/
├── controller/bloc/cards/     CardsBloc + event/state/side_effect
└── view/
    ├── model/                 CardViewModel: сущность → данные для UI
    └── widget/
        ├── cards_page.dart    роут-точка: DI блока, стартовое событие
        ├── cards_content.dart листенеры + композиция
        ├── card/              карточка, оверлей вердикта
        ├── streak/            индикатор стрика с анимацией роста
        └── states/            пустой стейт раунда
```

```
features/progress/presentation/
├── controller/bloc/progress/
└── view/
    ├── model/                 ProgressViewModel: сессия + за всё время → числа для UI
    └── widget/
        ├── progress_page.dart
        ├── progress_content.dart
        ├── stats/             карточки метрик, counter roll-up
        ├── history/           цепочка ✓/✗
        └── states/            пустой стейт «ещё нет ответов»
```

**Событие и transformer.** `CardsAnsweredEvent` обрабатывается с `droppable()`: пока идёт обработка ответа, второй свайп игнорируется — иначе быстрый двойной жест засчитается дважды. То же для рестарта.

**Side effect** — хаптика. Она не состояние: если положить её флагом в стейт, придётся сбрасывать флаг, и при любой перестройке она сработает повторно.

**Жест.** `flutter_card_swiper` даёт стопку и распознавание свайпа. Наши — пороги, наклон, оверлей, длительности и обратная связь. Виджет-обёртка изолирует пакет в одном файле: замена свайпера не должна трогать блок.

## 6. core

| Папка | Содержимое | Обоснование |
|---|---|---|
| `di/` | `injection.dart` + сгенерированный `injection.config.dart`, `@module` для Hive-боксов | Единая точка сборки зависимостей |
| `router/` | `AppRouter` с `AutoTabsRouter` на две вкладки | Маршруты типизированы, вкладка добавляется одной записью |
| `theme/` | `AppTheme` + токены: `AppColors`, `AppTypography`, `AppSpacing`, `AppRadii`, `AppDurations` | Ни одного магического числа в виджетах |
| `error/` | `Failure` (sealed) и `Result<T>` | §7 |
| `l10n/` | ARB и сгенерированные локализации | §10 |
| `extensions/` | `BuildContext`: `context.colors`, `context.text`, `context.l10n` | Убирает `Theme.of(context)` из каждого виджета |

**Сознательно нет:** обёртки над логгером (нет второй реализации — используем `dart:developer`), заготовки сетевого клиента, аналитики, фича-флагов. Всё это не проходит проверку «назови фичу ближайшего года, которая это использует».

## 7. Ошибки и Result

```dart
sealed class Result<T> { const Result(); }
final class Ok<T>  extends Result<T> { const Ok(this.value);    final T value; }
final class Err<T> extends Result<T> { const Err(this.failure); final Failure failure; }
```

- Репозитории возвращают `Result`, исключения наружу не выпускают.
- `Failure` — `sealed` в `core/error`; доменные подтипы живут в `<feature>/domain/error`.
- Блоки разбирают результат через `switch` — компилятор требует покрыть обе ветки.
- Внутри `infrastructure` исключения ловятся у самой границы и превращаются в `Failure`.

**Отказ хранилища не роняет приложение:** ошибка чтения колоды → фолбэк на ассет; ошибка чтения статистики → нули; ошибка записи → лог и продолжение.

## 8. DI

- `get_it` + `injectable`, генерация `injection.config.dart` через `build_runner`.
- Регистрации по слоям: репозитории — `@LazySingleton(as: Interface)`, use-case'ы — `@injectable`, блоки — `@injectable` и создаются на входе в экран.
- Асинхронное — через `@module`: открытие Hive-боксов до `runApp`.
- Тесты не поднимают контейнер: зависимости передаются в конструктор напрямую. Контейнер — деталь композиции, не способ доставки зависимостей внутрь классов.

## 9. Роутинг

`AutoTabsScaffold` с двумя вкладками, стартовая — карточки. Состояние вкладок сохраняется при переключении, что нужно и для колоды, и для повторного запуска анимации чисел.

Третий экран добавляется одной записью в списке маршрутов и одной вкладкой, без правок существующих страниц.

## 10. Локализация

- `flutter_localizations` + ARB, генерация штатной `flutter gen-l10n` — **без** `build_runner`, отдельного шага сборки не появляется.
- Локаль одна: `ru`. Второй язык = один новый ARB-файл.
- Доступ — через `context.l10n`.
- Ни одной строки интерфейса в виджетах: это правило приёмки UI-слайсов наравне с запретом магических чисел.
- Сгенерированные файлы исключаются из линтера и из `.claudeignore`.

## 11. Данные: JSON → Hive

```
assets/data/cards.json  ──(первый запуск / рост seed_version)──▶  Hive box "cards"
                                                                        │
                                                    CardJsonDto.fromJson │ toEntity
                                                                        ▼
                                                                   Deck (domain)
```

- `DeckRepositoryImpl` проверяет `seed_version`, при необходимости пересидирует, дальше читает из Hive.
- `CardJsonDto` — единственное место, знающее форму JSON. Домен о ней не знает.
- Ошибка Hive → чтение напрямую из ассета, приложение работает.
- Подробности боксов и ключей — `tech_stack.md`.

## 12. Тесты

`test/` зеркалит `lib/`. Обязательный минимум — домен и use-case'ы:

| Что | Чем |
|---|---|
| Правильность ответа: 4 комбинации суждения и истины | `flutter_test` |
| Стрик: +1 / обнуление / лучший за сессию | `flutter_test` |
| Точность, включая ноль ответов | `flutter_test` |
| История: 10 последних, вытеснение одиннадцатым | `flutter_test` |
| Политика сброса: обе реализации | `flutter_test` |
| `submitAnswer`: обновляет сессию и статистику за всё время | `flutter_test` + ручные фейки репозиториев |
| Блоки: последовательность состояний на ответ и рестарт | `bloc_test` |
| Виджеты: пустые стейты, оверлей вердикта | `flutter_test` — по остаточному времени |

Фейки репозиториев пишутся руками в `test/`, моки-пакеты не используются.

## 13. Как добавить новую фичу

Проверка того, что архитектура делает то, ради чего выбрана:

1. Спек в `01_product`, экраны в `02_design`, слайс в `03_engineering`.
2. `scaffold_feature.sh lib/features <name>` → слои → `prune_feature_skeleton.sh`.
3. Нужны чужие данные — подписаться на существующий репозиторий из `application` чужой фичи. Ни одного файла в чужой фиче не правится.
4. Маршрут — одна запись в `AppRouter`.
5. Регистрации — аннотации, `build_runner`, ничего руками в контейнере.
6. Тексты — в ARB. Цвета и размеры — в токенах.
7. `FEATURE.md` финальным шагом.

Ни один из шагов не требует правки существующих фич. Это и есть проверяемое содержание слова «расширяемость» в этом проекте.
