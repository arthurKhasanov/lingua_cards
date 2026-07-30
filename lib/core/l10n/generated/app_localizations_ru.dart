// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get homeStatsLearned => 'Выучено';

  @override
  String get homeStatsBestStreak => 'Лучший стрик';

  @override
  String get homeStatsStreak => 'Стрик';

  @override
  String get homeAnswersCorrect => 'Верно';

  @override
  String get homeAnswersWrong => 'Ошибок';

  @override
  String homeAccuracy(int percent) {
    return '$percent% точность';
  }

  @override
  String get homeStartButton => 'Начать изучение';

  @override
  String get homeAllLearnedTitle => 'Все 50 слов выучены';

  @override
  String get homeAllLearnedBody =>
      'Больше учить нечего — и это хороший результат';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsThemeTitle => 'Тема';

  @override
  String get settingsThemeSystem => 'Как в системе';

  @override
  String get settingsThemeLight => 'Светлая';

  @override
  String get settingsThemeDark => 'Тёмная';

  @override
  String get studyStreakLabel => 'Стрик';

  @override
  String studyBestStreakShort(int value) {
    return 'рекорд $value';
  }

  @override
  String get studyCloseButton => 'Закрыть';

  @override
  String get studyWordLearned => 'Слово выучено';

  @override
  String studyRoundCounter(int position, int total) {
    return '$position / $total';
  }

  @override
  String get studySwipeHint => 'Вправо — перевод верный, влево — ложный';

  @override
  String roundResultScore(int correct, int total) {
    return '$correct из $total';
  }

  @override
  String roundResultAccuracy(int percent) {
    return '$percent% точность';
  }

  @override
  String get roundResultRestart => 'Начать заново';

  @override
  String get roundResultDone => 'Готово';
}
