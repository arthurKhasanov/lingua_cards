# Study — tasks

**Feature contract:** `./FEATURE.md` · **Updated:** 2026-07-30
**Order:** блок → view-model → композиция → карта → жест → индикаторы → обратная связь → итог. Жест (T5) стоит после карты, потому что тянуть нечего, пока карты нет.
**Токены:** каждое число — из `docs/02_design/outputs/design_tokens.md`. **Раскладка:** `screens.md` §2. **Строки:** ключи ARB из `content.md`; эмодзи плашки — не ARB, это символы.
**Данные:** `vocabulary` собран, use-case'ы `StartRound`/`RestartRound`/`SubmitAnswer` и `StreakRepository` готовы, фейки не нужны.

## Что решено до кода

1. **Жест — `flutter_card_swiper`** (решение основателя 2026-07-30). Отменены: порог по скорости и пружинный `cardSnapBack` — у пакета нет ни того, ни другого. Отступления помечены ⚠️ в `product_spec.md` §6.5 и §11 и **обязаны попасть в README**.
2. **Знаки суждения скрыты в покое** и выезжают из-за края экрана со стороны тяги, поверх карты (`decisions.md` 2026-07-30). Слева 👎, справа 👍 — сторона совпадает с направлением жеста.

## Ready

- [x] **T1 — Скаффолд и `StudyBloc`** — 9 тестов; отклонение: блок инжектит `WordPoolRepository` и **перечитывает** прогресс после ответа вместо инкремента
  - Files: `presentation/controller/bloc/study/study_bloc.dart` + части `_event`, `_state`, `_side_effect`; барели
  - Honors: правила 1, 8, 9, 10, 13
  - Как: скилл `feature-structure-clean-code-builder`, затем `scaffold_feature.sh lib/features study`. `sealed` события: `StudyStarted`, `StudyAnswerSubmitted(verdict)`, `StudyRoundRestarted`, `StudyFinished`. `sealed` состояния: `StudyLoading` / `StudyInProgress` / `StudyRoundResult` / `StudyFailure`, общие данные в базовом классе. `droppable()` на ответ и рестарт. Side effect — **один** `StudyAnswerFeedbackEffect(isCorrect, learnedWord?, withConfetti)` через `Stream`, не флаг в состоянии
  - Acceptance: `withConfetti = learnedWord != null && !previousAnswerLearnedWord`, серия обнуляется на старте и рестарте; `learnedWord` берётся из `Answer`, **нигде не сравниваются счётчики** (правило 13); второй свайп во время обработки не даёт второго ответа; текущий стрик в блоке не хранится — приходит из `StreakRepository`
  - Verify: `bloc_test` — ответ верный/неверный, десятый ответ даёт `StudyRoundResult`, рестарт даёт тот же состав, два запоминания подряд дают конфетти только на первом, ответ по запомненному слову двигает стрик и не двигает прогресс

- [x] **T2 — View-model'и** — плюс `ringFraction`; `total` берётся из длины раунда, не из `Round.size`
  - Files: `presentation/view/model/study_card_view_model.dart`, `round_result_view_model.dart`
  - Honors: правила 6, 11
  - Как: `StudyCardViewModel` — слово, предложенный перевод, число заполненных галочек (0..3) из `progressByWordId`. `RoundResultViewModel` — «N из 10», процент, доля заполнения кольца
  - Acceptance: галочек столько, каков прогресс слова; у запомненного слова три; процент округляется как в `Round.accuracyPercent`; форматирование — здесь, арифметики нет
  - Verify: `flutter test` — юнит-тесты на оба, включая раунд короче 10 карт

- [x] **T3 — Роут-точка и композиция** — плюс состояние `StudyFailure` на экране: «всё выучено» и отказ словаря выглядят одинаково
  - Files: `presentation/view/widget/study_page.dart` (заменяет заглушку слайса 01), `study_content.dart`, `listener/study_feedback_listener.dart`
  - Honors: правила 8, 15
  - Как: `study_page.dart` — `BlocProvider` из `getIt` + `StudyStarted`. `study_content.dart` — композиция: чип стрика, шарики, область карты, плашка алерта поверх. Листенер side effect в своём файле
  - Acceptance: `TODO(feature study)` снят; ни `Widget _buildXxx()`, ни данных из стейта через конструкторы детей
  - Verify: `flutter analyze`, запуск на симуляторе

- [x] **T4 — Карта** — как запланировано, автоуменьшение слова и перевода через `FittedBox`
  - Files: `card/study_card.dart`, `card/word_progress_checks.dart`
  - Honors: правило 6; `screens.md` §2.3
  - Как: `surface`, `radiusCard`, `shadowCard`, clay-подсветка, внутренний отступ `cardPadding`. Слово `wordPrimary` с автоуменьшением до `wordMinFontSize`, разделитель `border` 1 pt шириной 40%, перевод `translation` с автоуменьшением до `translationMinFontSize`, три галочки прижаты к низу
  - Acceptance: обрезки нет ни у слова, ни у перевода — только уменьшение; галочка отличается от шарика раунда формой (`radiusTick`), глифом (`checkmark`) и цветом (`primary`, не `verdictTrue`); красного на карте нет
  - Verify: виджет-тест на длинное слово и на 0/1/2/3 галочки

- [x] **T5 — Жест и стопка** — собрано; **на устройстве не проверено** (см. Founder tasks)
  - Files: `card/swipe_card_stack.dart`
  - Honors: правила 2, 4, 14; `design_tokens.md` §7
  - Как: **единственный файл, знающий про `flutter_card_swiper`.** `threshold` из `swipeDistanceThreshold`, `maxAngle` из `cardMaxTiltDeg`, `duration` из `cardFlyOut`, `numberOfCardsDisplayed: 2`, `isLoop: false`. `cardBuilder` отдаёт `horizontalOffsetPercentage` → `t = clamp(|percent| / (threshold), 0, 1)` — **один `t`** на наклон, оверлей и знак. Хаптика `HapticFeedback.mediumImpact()` в момент пересечения порога, флаг внутри виджета гасит повторные срабатывания до возврата
  - Acceptance: `onSwipe` отправляет `StudyAnswerSubmitted` с суждением по направлению; snap back не отправляет ничего (правило 4) и не даёт хаптики; ни один тип из пакета не виден за пределами файла — проверяется грепом `CardSwiper` по `lib/`
  - Verify: прогон **на физическом iPhone** — хаптика и ощущение жеста на симуляторе не проверяемы

- [x] **T6 — Оверлей и знак суждения** — по ревизии от основателя: знак выезжает со стороны тяги, 4 виджет-теста
  - Files: `card/verdict_overlay.dart`, `card/verdict_sign.dart`
  - Honors: правило 3; `design_tokens.md` §7, §9
  - Как: оверлей — линейный градиент от края тяги к центру, `overlayWidthFactor` ширины карты, альфа `0 → overlayMaxAlpha`, цвет `verdictTrue`/`verdictFalse`. Знак — `CupertinoIcons.hand_thumbsup_fill` / `hand_thumbsdown_fill`, **поверх карты у края экрана**, выезжает из-за края: размер `verdictSignSize → verdictSignSizeMax`, opacity `0 → 1`, цвет `textSecondary → verdict*`. Появление с `dragStartThreshold`
  - Acceptance: в покое (`t == 0`) знака нет и оверлея нет; знак появляется **со стороны тяги**; всё считается от того же `t`, что наклон, поэтому максимум достигается ровно на пороге; знак — вектор, не эмодзи
  - Verify: виджет-тест на `t = 0`, `0.5`, `1.0` для обеих сторон

- [x] **T7 — Шарики раунда** — как запланировано, включая короткий раунд
  - Files: `progress_dots/round_progress_dots.dart`, `progress_dots/round_progress_dot.dart`
  - Honors: правило 5; `design_tokens.md` §8
  - Как: glass-полоса `surfaceGlass` + блюр + `radiusChip`, внутренний отступ `sm`. Шарик `pipSize`, промежуток `pipGap`; пустой — прозрачный с контуром `indicatorBorder`, заполненный — `verdictTrue`/`verdictFalse` целиком, наливается за `pipFill`
  - Acceptance: шариков ровно столько, сколько карт в раунде (правило «раунд короче 10» — шариков столько же); порядок фиксирован слева направо; ответы по запомненным словам красят шарик как любые другие
  - Verify: виджет-тест на 10 и на 4 карты, на смесь верных и неверных

- [x] **T8 — Чип стрика** — `streakBump` только на рост, обнуление без анимации
  - Files: `streak/streak_chip.dart`
  - Honors: `screens.md` §2.1
  - Как: glass-чип слева сверху. `studyStreakLabel` с числом `titleLarge` цветом `streak`, под ним `studyBestStreakShort` `footnote` / `textSecondary`. Пламя — `CupertinoIcons.flame_fill`, не эмодзи. Рост — `streakBump` на числе; обнуление **не анимируется**
  - Acceptance: числа табличные, вёрстка не дёргается; при `reduceMotion` подскока нет; текущий стрик приходит из `StreakRepository`, а не из блока
  - Verify: виджет-тест на рост и на обнуление

- [x] **T9 — Смайлик-алерт** — `AnswerAlertHost` с поколениями: поздний таймер не гасит только что показанную плашку
  - Files: `feedback/answer_alert.dart`, `feedback/alert_emoji.dart`
  - Honors: правила 7, 8, 15
  - Как: реакция на side effect. `surface`, `radiusChip`, `shadowAlert`, отступ `md` под полосой шариков. Появление `alertIn` со сдвигом сверху на `sm`, держится `alertHold`, уходит `alertOut`. Наборы эмодзи — из `content.md`: 🎯👏✨💪 и 😮🙈😳🤨, **без 👍/👎**. При `learnedWord != null` добавляется `studyWordLearned` стилем `label`
  - Acceptance: `IgnorePointer` — следующий свайп возможен, пока плашка видна (правило 15); один эффект даёт **один** алерт, а не два наложенных; набор эмодзи не пересекается со знаками суждения (правило 7)
  - Verify: виджет-тест: плашка появляется, держится, уходит; свайп во время показа доходит до карты

- [x] **T10 — Конфетти** — два источника, красного нет, при reduce motion не запускается
  - Files: `feedback/learned_confetti.dart`
  - Honors: правила 9, 16
  - Как: `confetti` пакетом, два источника от нижних углов области карты, вверх к центру, длительность `confetti`. Цвета: `primary`, `verdictTrue`, `streak`, `confettiAccent` — красного нет. `IgnorePointer` поверх. При `reduceMotion` не запускается вовсе, плашка при этом остаётся
  - Acceptance: летит только когда `withConfetti`; ввод не блокируется; частицы не заходят на верхнюю треть карты
  - Verify: виджет-тест на запуск/незапуск, прогон на устройстве
  - Note: **первый кандидат на рез**, если время закончится (`product_spec.md` §1)

- [x] **T11 — Итог раунда** — кольцо своим `CustomPainter`, 3 теста
  - Files: `states/round_result_panel.dart`, `states/result_ring.dart`
  - Honors: правила 11, 12; `screens.md` §2.6
  - Как: панель `surface` + `radiusCard` + `shadowCard` на месте карты, кроссфейд `normal`. Кольцо `ringDiameter` × `ringStroke`, трек `indicatorBorder` @ 30%, заполнение `verdictTrue` от 12 часов, `ringFill`; при `reduceMotion` сразу конечное. В центре `roundResultScore` и `roundResultAccuracy`, оба табличными. Кнопки: `roundResultRestart` заполненная `primary`, `roundResultDone` текстовая
  - Acceptance: **шарики и чип стрика остаются видны** (правило 11) — иначе пользователь не увидит, на каких картах ошибся; «Начать заново» вызывает `RestartRound` с тем же составом; красного в кольце нет
  - Verify: виджет-тест на 8/10 и на короткий раунд; прогон на симуляторе

- [ ] **T12 — `Hero`-пара и прогон на устройстве** — `Hero` объявлен с обеих сторон через `core/router/hero_tags.dart`. Первый прогон основателем 2026-07-30 вскрыл четыре дефекта (глифы, просвечивающий хоум, лишняя карта, утечка таймера) — все исправлены; **нужен повторный прогон**
  - Files: `card/study_card.dart` (обёртка `Hero`), `lib/features/home/TASKS.md` (снять блокер T8)
  - Honors: `home/FEATURE.md` правило 6; `architecture.md` §9
  - Как: карта раунда получает `Hero` с тегом `HomeDeck.heroTag`. Проверить, что подъём колоды продолжается в карту одним движением
  - Acceptance: переход читается как одно движение; фон не мигает; при `reduceMotion` — кроссфейд
  - Verify: **физический iPhone**: жест, хаптика, плавность анимаций, полный проход раунда из 10 карт с запоминанием слова
  - Note 2026-07-30: тег переехал в `lib/core/router/hero_tags.dart`. Читать его из `home` в `study` было бы импортом чужого `presentation`, что запрещено `architecture.md` §2

## Blocked

- [ ] **T12** → нужен человек. Агент не может нажать по экрану симулятора: `simctl` не имеет команды тапа, а AppleScript через System Events заблокирован политикой Accessibility. Проверено — не предположено. Всё, что за тапом (переход колодой, свайп, хаптика, вылет карты, snap back, плашка, конфетти, итог), собрано и покрыто тестами, но глазами не видено

## Done

Пока ничего.

## Deviations worth remembering

- 2026-07-30 — **`cupertino_icons` отсутствовал в `pubspec.yaml`**, из-за чего все восемь `CupertinoIcons` рисовались квадратами с вопросом, включая знаки суждения. Поймано глазами на устройстве; `find.byIcon` в тестах проходил, потому что ищет код глифа, а не отрисовку. Урок: виджет-тест не отвечает на вопрос «видно ли это».
- 2026-07-30 — **`opaque: false` у маршрута показывал хоум под экраном изучения.** Флаг был не нужен с самого начала: градиент живёт в `AppShell` выше роутера, `Scaffold` прозрачен, фон общий и без него.
- 2026-07-30 — **`numberOfCardsDisplayed` снижено до 1.** Двойка показывала края второй карты вокруг активной, а `screens.md` §2.3 описывает на этом экране одну карту: стопка — язык хоума.
- 2026-07-30 — **таймер плашки не отменялся при уходе с экрана** (`Future.delayed` → `Timer` с отменой в `dispose`). Нашёл виджет-тест: «A Timer is still pending even after the widget tree was disposed».

- 2026-07-30 — **блок перечитывает прогресс из хранилища после каждого ответа**, а не увеличивает своё значение на единицу. Первая версия инкрементировала — это положило бы правило «верный ответ +1, ошибка ничего, стоп на трёх» во второе место. Ценой стало лишнее чтение бокса на ответ; хранилище локальное, чтение стоит микросекунды.
- 2026-07-30 — **`StudyBloc` инжектит `WordPoolRepository`** напрямую. `architecture.md` §4 это разрешает: простое чтение блок делает через интерфейс, use-case заводится под оркестрацию.
- 2026-07-30 — **тег `Hero` живёт в `core/router/hero_tags.dart`**, а не в `HomeDeck`. Обе фичи держат по концу перехода, и `study`, читающий константу из `home/presentation`, нарушил бы §2 архитектуры.
- 2026-07-30 — **`CardSwiperDirection` — не enum**, а угол в обёртке, поэтому направление разбирается через `isCloseTo`, а не `switch`. Выяснено чтением исходников пакета: `switch` по нему не компилируется как исчерпывающий.

- 2026-07-30 — **порог по скорости и пружинный snap back не реализованы**: у `flutter_card_swiper` нет ни того, ни другого API, а основатель подтвердил выбор пакета. ТЗ формулирует snap back через velocity, поэтому это отступление от ТЗ, а не деталь реализации — помечено ⚠️ в `product_spec.md` §6.5 и §11 и должно быть названо в README.
- 2026-07-30 — **знаки суждения скрыты в покое** и выезжают со стороны тяги поверх карты. Цена: первый свайп делается наугад, раньше знак объяснял семантику до жеста. Смягчено появлением с 8 pt сдвига — до отпускания, то есть до того, как ответ засчитан.

## Founder tasks

- [ ] **Держать iPhone разблокированным и доверенным** — T5 и T12 без устройства не закрываются: хаптика и ощущение жеста на симуляторе не проверяемы
- [ ] Назвать в README отступления ⚠️ из `product_spec.md` §11, включая два новых про velocity и пружину
