# Vocabulary — tasks

**Feature contract:** `./FEATURE.md` · **Updated:** 2026-07-30
**Order:** сверху вниз, снизу вверх по слоям: `domain` → `application` → `infrastructure`. Задача не начинается, пока выше есть неотмеченная блокирующая.
**Правила по номерам** — из `./FEATURE.md` §«Правила поведения». Числа в задачах не пересказываются: если задача говорит «порог», значение берётся из правила.
**Тесты — часть задачи, а не отдельный пункт.** Таблица «что обязано быть покрыто» из `docs/01_product/handoffs/TO_engineering.md` разложена по приёмкам ниже; ни одна задача не закрыта, пока `flutter analyze` и `flutter test` не зелёные.
**Зависимостей от дизайна нет:** у модуля нет UI. Он мог собираться до слайса 01 и не ждал токенов.

## Ready

- [x] **T1 — Развернуть скелет фичи и три value object'а** — как запланировано, 5 тестов
  - Files: `domain/value_object/verdict/verdict.dart`, `domain/value_object/word_pool/word_pool.dart`, `domain/value_object/streak/streak.dart`, барели своих папок
  - Honors: правила 1, 7
  - Как: сначала скилл `feature-structure-clean-code-builder`, затем `scaffold_feature.sh lib/features vocabulary`. `Verdict` и `WordPool` — `enum`; `Streak` — `final class extends Equatable` с `current`/`best` и **чистыми** переходами `onCorrect()` / `onWrong()`, возвращающими новый `Streak`
  - Acceptance: `Streak(current: 2, best: 5).onCorrect()` даёт `current: 3, best: 5`; `.onWrong()` даёт `current: 0, best: 5`; `Streak(current: 5, best: 5).onCorrect()` поднимает и рекорд. `WordPool` перечисляет ровно `unseen`, `learning`, `learned`; обратного перехода в типе нет
  - Verify: `flutter test test/features/vocabulary/domain/value_object/streak_test.dart` — последовательность ✓✓✗✓ даёт `current: 1, best: 2`

- [x] **T2 — Завести сущности домена** — отклонение: `Round.size` и `WordProgress.threshold` живут на сущностях
  - Files: `domain/entity/word/word.dart`, `entity/study_card/study_card.dart`, `entity/word_progress/word_progress.dart`, `entity/round/round.dart`, `entity/answer/answer.dart`, `entity/vocabulary_stats/vocabulary_stats.dart`, барели
  - Honors: правила 2, 4, 8
  - Как: все — `final class extends Equatable`, чистый Dart, ни одного импорта Flutter. `StudyCard` несёт `word`, `proposedTranslation`, `isTranslationCorrect`. `Answer` несёт `card`, `verdict`, `isCorrect`, `learnedWord` (`Word?`). `Round` — `cards`, `position`, `answers`, плюс `isFinished` и `correctCount` как геттеры. `WordProgress` — `wordId` + `correctCount`, конструктор не пропускает значение вне 0..порога
  - Acceptance: `VocabularyStats` держит `learned`, `learning`, `bestStreak`, где `learning` — **число слов с прогрессом 1..2**, а не размер пула `learning` (`01_product/outputs/content.md`, ключ `homeStatsLearning`). Расхождение этих двух чисел — не баг, а определение
  - Verify: `flutter analyze` + тест на `Round.correctCount` и `isFinished` на пустом, частичном и полном раунде

- [x] **T3 — `VocabularyFailure`** — отклонение: `core/error/Failure` пришлось сделать `abstract base` вместо `sealed`
  - Files: `domain/error/vocabulary/vocabulary_failure.dart`
  - Honors: правило 12
  - Как: ветки под то, что действительно может случиться: `nothingLeftToLearn` (все 50 в `learned`), `emptyDictionary` (ассет пустой или не разобрался), `storageUnavailable`. Наследует `Failure` из `core/error`
  - Acceptance: `Failure` из `core` не расширяется под каждый вызов; трёх ветвей достаточно, чтобы блок мог различить «учить нечего» и «сломалось»
  - Verify: `flutter analyze`

- [x] **T4 — `learning_rules.dart`: порог, неубывание, переход** — плюс `didJustLearn` и `countInProgress`
  - Files: `domain/helpers/learning_rules.dart`
  - Honors: правила 2, 3, 8
  - Как: чистые функции без состояния. `nextProgress(current, isCorrect)`, `isLearned(progress)`, `poolFor(progress)`. Порог — константа здесь, и только здесь
  - Acceptance: последовательность ✓✗✓ даёт 2 — ошибка прогресс не уменьшает; третий верный ответ даёт `isLearned == true` в том же вызове; ответ по слову из `learned` прогресс не меняет
  - Verify: `flutter test test/features/vocabulary/domain/helpers/learning_rules_test.dart`

- [x] **T5 — `translation_picker.dart`: верный или ложный перевод** — плюс фолбэк, когда занять перевод не у кого
  - Files: `domain/helpers/translation_picker.dart`
  - Honors: правила 6, 9
  - Как: `pickTranslation(Word target, List<Word> others, Random random)` → `StudyCard`. `Random` **параметром**, не полем и не глобалью. Ложный перевод берётся у другого слова; в датасете нет повторяющихся переводов, поэтому он гарантированно отличается от верного (`content.md`) — на это опирается корректность, и в коде это должно быть сказано комментарием, а не подразумеваться
  - Acceptance: при `Random(42)` доля ложных на 1000 вызовах близка к половине; при `others` из одного элемента ложный перевод не равен верному; `isTranslationCorrect` всегда согласован с `proposedTranslation`
  - Verify: `flutter test test/features/vocabulary/domain/helpers/translation_picker_test.dart`

- [x] **T6 — `round_builder.dart`: добор и сборка раунда** — как запланировано, 31 тест по домену
  - Files: `domain/helpers/round_builder.dart`
  - Honors: правила 4, 5, 9
  - Как: две чистые функции. `topUpLearning(learning, unseen, random)` формулируется как «довести `learning` до размера раунда» и возвращает новые списки — идемпотентно: повторный вызов на полном пуле ничего не сжигает. `buildRound(words, progress, random)` собирает карты через `translation_picker`, по одной на слово, порядок перемешан
  - Acceptance: добор из 0 берёт 10; из 7 берёт 3; из 10 не берёт ничего; при `unseen` короче нужного пул добирается частично и раунд получается короче 10 карт. В раунде ни одно слово не повторяется
  - Verify: `flutter test test/features/vocabulary/domain/helpers/round_builder_test.dart`

- [x] **T7 — Интерфейсы репозиториев** — плюс `PoolsSnapshot`: пулы и прогресс пишутся одним вызовом
  - Files: `application/repository/word_source_repository.dart`, `word_pool_repository.dart`, `streak_repository.dart`, барел слоя
  - Honors: правила 10, 12
  - Как: `abstract interface class`, все методы возвращают `Result<T>` из `core/error`. `WordPoolRepository` отдаёт `Stream` пулов и прогресса — на него подпишется `home`, чтобы числа не зависели от того, откуда пользователь вернулся (`architecture.md` §3). `StreakRepository` отдаёт `Stream` и держит **текущий** стрик, потому что в блоке он обнулялся бы при выходе на хоум
  - Acceptance: ни одного упоминания Hive, `Box`, JSON или ассета в этом слое. Ни одного `throw`
  - Verify: `flutter analyze` + грепом убедиться, что `application/` не импортирует `infrastructure/`

- [x] **T8 — Use-case `StartRound`** — отклонение: пустые пулы читаются как «все слова в unseen»
  - Files: `application/use_case/start_round.dart`
  - Honors: правила 4, 5
  - Как: добор пула через `round_builder` → запись пулов → сборка раунда. Добор вызывается **здесь**, не в блоке
  - Acceptance: все 50 слов в `learned` → `Err(VocabularyFailure.nothingLeftToLearn)`, а не пустой раунд; пул `learning` после вызова записан в хранилище, а не только в памяти
  - Verify: `flutter test` с ручными in-memory фейками репозиториев из `test/`

- [x] **T9 — Use-case `RestartRound`** — как запланировано, включая структурный тест «пулы тронуть нечем»
  - Files: `application/use_case/restart_round.dart`
  - Honors: правила 4, 11
  - Как: принимает список `wordId` прошедшего раунда, пересобирает состав по **актуальному** прогрессу, переводы и порядок выбираются заново. В конструктор **не передаётся** `WordPoolRepository` в части операций записи пулов — доступа к добору нет по конструкции, а не по договорённости
  - Acceptance: состав слов после рестарта совпадает с исходным, включая ставшие `learned`; пулы не изменились ни на одно слово; галочки прогресса на картах отражают актуальные значения, а не снимок на момент старта раунда
  - Verify: `flutter test` — вызвать рестарт после ответа, переведшего слово в `learned`, и сверить состав и пулы

- [x] **T10 — Use-case `SubmitAnswer`** — как запланировано
  - Files: `application/use_case/submit_answer.dart`
  - Honors: правила 2, 3, 7, 8
  - Как: сверка суждения с истиной карты → прогресс через `learning_rules` → перенос пула при достижении порога → стрик → запись. Возвращает `Answer`, где `learnedWord` не null **только** если этим ответом слово запомнено: факт приходит из домена готовым, блок его не вычисляет
  - Acceptance: 4 комбинации суждения и истины дают верный `isCorrect`; ответ по слову из `learned` меняет стрик и не меняет ни прогресс, ни пулы; отказ записи в хранилище не бросает исключение и не отменяет уже посчитанный `Answer`
  - Verify: `flutter test test/features/vocabulary/application/use_case/submit_answer_test.dart`

- [x] **T11 — `WordJsonDto` и чтение ассета** — отклонение: копия словаря в Hive отменена
  - Files: `infrastructure/dto/json/word/word_json_dto.dart`, `infrastructure/repository/asset_word_source_repository.dart`
  - Honors: правило 12
  - Как: `fromJson` + `toEntity`, единственное место, знающее форму JSON. `id` — UUID из ассета, **не** генерируется и не пересобирается из слова (`content.md`). Исключения ловятся у границы и превращаются в `VocabularyFailure`
  - Acceptance: 50 слов читаются из `assets/data/words.json`; битый или отсутствующий ассет даёт `Err`, а не исключение; DTO не виден за пределами `infrastructure`
  - Verify: `flutter test` на реальном ассете через `rootBundle` в тесте и на подсунутом битом JSON

- [x] **T12 — Сидирование словаря и `HiveWordPoolRepository`** — отклонение: `seed_version` не нужен, сидирование идемпотентно по составу id
  - Files: `application/use_case/seed_vocabulary.dart`, `infrastructure/repository/hive_word_pool_repository.dart`
  - Honors: правила 1, 12; краевые случаи «первый запуск», «обновился words.json», «отказ чтения/записи Hive»
  - Как: сидирование сравнивает `seed_version` бокса с версией в коде, перезаписывает `words/items` и кладёт **новые** идентификаторы в `unseen`, не трогая прогресс существующих. Репозиторий пишет пулы и прогресс после каждого ответа и толкает новое значение в `Stream`. Отказ бокса (`HiveBoxes` отдаёт `null`) означает пустые пулы и `Err` на запись, а не падение
  - Acceptance: повторный запуск не сидирует заново; рост `seed_version` пересидирует и **сохраняет** прогресс по существующим UUID; при `null`-боксе use-case'ы работают, приложение живёт, запись возвращает `Err`
  - Verify: `flutter test` с `Hive.init` во временный каталог + отдельный кейс с `HiveBoxes` из одних `null`
  - Note: `SeedVocabulary` не был в файловой карте `FEATURE.md` — добавлен, потому что сидирование трогает два бокса и два репозитория, то есть является оркестрацией. Карту и changelog контракта обновить в этой же задаче

- [x] **T13 — `HiveStreakRepository`** — как запланировано
  - Files: `infrastructure/repository/hive_streak_repository.dart`
  - Honors: правило 7
  - Как: рекорд в боксе `streak/best`, **текущий стрик — в памяти реализации**. Рекорд обновляется только когда текущий его превысил
  - Acceptance: рекорд не убывает никогда; перезапуск приложения обнуляет текущий и сохраняет рекорд; выход на хоум и возврат текущий стрик **не** обнуляют
  - Verify: `flutter test` — последовательность ✓✓✗✓ и пересоздание репозитория поверх того же бокса

- [x] **T14 — Регистрации в DI и чистка скелета** — плюс `core/di/random_module.dart`
  - Files: `infrastructure/repository/*` (аннотации), `application/use_case/*` (аннотации), `lib/main.dart`
  - Honors: правило 10
  - Как: репозитории — `@LazySingleton(as: Interface)`, use-case'ы — `@injectable`. `SeedVocabulary` вызывается из `main.dart` после `configureDependencies()` и до `runApp`. Затем `tool/prune_feature_skeleton.sh lib/features/vocabulary` — **после** наполнения слоёв, иначе снесёт скелет; папка `presentation` у модуля исчезает
  - Acceptance: `dart run build_runner build` проходит; в дереве фичи нет пустых папок и битых `export`; приложение стартует, сидирование выполняется один раз
  - Verify: `flutter analyze`, `flutter test`, запуск на симуляторе + повторный запуск

## Blocked

Ничего. Дизайн модулю не нужен, слайс 01 закрыт.

## Done

Пока ничего.

## Deviations worth remembering

- 2026-07-30 — **словарь не копируется в Hive, и `seed_version` не заводится.** `tech_stack.md` предполагал бокс `words` с 50 записями и версией сида. Копия не даёт ничего: ассет едет в бандле и всегда читаем, зато появляется второй источник истины, который может разойтись с первым. Вместо версии сида `SeedVocabulary` сравнивает состав идентификаторов: чего нет ни в одном пуле — то новое. Так сидирование идемпотентно по построению, а не по честности счётчика, и выросший словарь доезжает до старой установки сам. Бокс `words` остался пустым — снимается в задачах фичи `home`, если так и не понадобится.
- 2026-07-30 — **`StartRound` читает полностью пустые пулы как «ни одно слово ещё не показано»** и берёт `unseen` из словаря. Без этого отказ хранилища и первый запуск до сидирования давали `NothingLeftToLearn` на полном словаре — вскрыто тестом, а не глазами.
- 2026-07-30 — **`PoolsSnapshot` вместо трёх отдельных операций над пулами.** Перенос слова и рост прогресса принадлежат одному ответу: процесс, убитый между двумя записями, оставил бы слово в `learning` с прогрессом «выучено».

- 2026-07-30 — **`core/error/Failure` был `sealed` и не давал фиче завести свою ошибку.** Стал `abstract base`: `VocabularyFailure` расширяет его, а `implements` по-прежнему запрещён, так что `cause` и равенство никуда не деваются. Исчерпывающий `switch` по *всем* отказам приложения не нужен — нужны исчерпывающие switch'и по sealed-поддереву каждой фичи, и они остались.
- 2026-07-30 — **порог 3 живёт в `WordProgress.threshold`, размер раунда 10 — в `Round.size`**, а не в `learning_rules`/`round_builder`, как обещал план. Причина: `WordProgress` валидирует 0..порог в конструкторе, и если бы порог лежал в `helpers`, получился бы цикл импортов `entity` ↔ `helpers`. `LearningRules.threshold` реэкспортирует значение, так что точка правки по-прежнему одна.
- 2026-07-30 — **`TranslationPicker` получил фолбэк:** если занять ложный перевод не у кого (словарь из одного слова, или все переводы совпали), предлагается верный. Инвентарь ложных переводов сочинять нельзя — пользователь начнёт спорить с приложением, а это ломает всю механику как «честную».
- 2026-07-30 — в `FEATURE.md` §«Состояние и хранилище» стояло «при достижении прогресса 5», при пороге 3 во всех правилах и в спеке. Опечатка исправлена в контракте, а не обойдена в коде.
- 2026-07-30 — `SeedVocabulary` добавлен в `application/use_case/` сверх файловой карты контракта: сидирование — оркестрация двух боксов, а не чтение ассета, и в реализации репозитория ему места нет.

## Founder tasks

- [ ] Ничего для этого модуля: UI нет, устройство не нужно, доступов не требуется. Прогон на физическом iPhone станет обязательным на задачах фичи `study` — там жесты и хаптика
