import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// Home: label under the size of the learned pool
  ///
  /// In ru, this message translates to:
  /// **'Выучено'**
  String get homeStatsLearned;

  /// Home: label under the all-time best streak, not a per-session value
  ///
  /// In ru, this message translates to:
  /// **'Лучший стрик'**
  String get homeStatsBestStreak;

  /// Home: label under the current streak, the run happening right now
  ///
  /// In ru, this message translates to:
  /// **'Стрик'**
  String get homeStatsStreak;

  /// Home: label before the all-time count of correct answers
  ///
  /// In ru, this message translates to:
  /// **'Верно'**
  String get homeAnswersCorrect;

  /// Home: label before the all-time count of wrong answers
  ///
  /// In ru, this message translates to:
  /// **'Ошибок'**
  String get homeAnswersWrong;

  /// Home: share of correct answers of all answers, all-time
  ///
  /// In ru, this message translates to:
  /// **'{percent}% точность'**
  String homeAccuracy(int percent);

  /// Home: caption on the deck that opens the study screen
  ///
  /// In ru, this message translates to:
  /// **'Начать изучение'**
  String get homeStartButton;

  /// Home: title of the all-learned state
  ///
  /// In ru, this message translates to:
  /// **'Все 50 слов выучены'**
  String get homeAllLearnedTitle;

  /// Home: body of the all-learned state, start button disabled
  ///
  /// In ru, this message translates to:
  /// **'Больше учить нечего — и это хороший результат'**
  String get homeAllLearnedBody;

  /// Home: accessibility label of the gear button; the button itself is a glyph
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settingsTitle;

  /// Settings sheet: heading over the three theme choices
  ///
  /// In ru, this message translates to:
  /// **'Тема'**
  String get settingsThemeTitle;

  /// Settings sheet: follow the iOS appearance — the default
  ///
  /// In ru, this message translates to:
  /// **'Как в системе'**
  String get settingsThemeSystem;

  /// Settings sheet: always the light scheme
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get settingsThemeLight;

  /// Settings sheet: always the dark scheme
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get settingsThemeDark;

  /// Study: label next to the current streak value
  ///
  /// In ru, this message translates to:
  /// **'Стрик'**
  String get studyStreakLabel;

  /// Study: best streak, follows the current streak after a middot
  ///
  /// In ru, this message translates to:
  /// **'рекорд {value}'**
  String studyBestStreakShort(int value);

  /// Study: accessibility label of the close button that returns to home; the button itself is a glyph
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get studyCloseButton;

  /// Study: alert text over the emoji when a word reached the learned pool
  ///
  /// In ru, this message translates to:
  /// **'Слово выучено'**
  String get studyWordLearned;

  /// Study: position in the round under the pip strip — the pips carry correctness, this carries how far along the round is
  ///
  /// In ru, this message translates to:
  /// **'{position} / {total}'**
  String studyRoundCounter(int position, int total);

  /// Study: standing hint under the card. States the meaning of the swipe, not that it advances: the verdict signs are hidden until the gesture starts, so this is the only thing explaining the mechanic before the first swipe
  ///
  /// In ru, this message translates to:
  /// **'Вправо — перевод верный, влево — ложный'**
  String get studySwipeHint;

  /// Round result: correct answers out of total cards, inside the ring
  ///
  /// In ru, this message translates to:
  /// **'{correct} из {total}'**
  String roundResultScore(int correct, int total);

  /// Round result: accuracy percentage under the score
  ///
  /// In ru, this message translates to:
  /// **'{percent}% точность'**
  String roundResultAccuracy(int percent);

  /// Round result: replays the very same round composition
  ///
  /// In ru, this message translates to:
  /// **'Начать заново'**
  String get roundResultRestart;

  /// Round result: returns to home
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get roundResultDone;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
