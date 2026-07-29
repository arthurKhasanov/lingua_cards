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

  /// Home: label under the count of words with progress 1..2
  ///
  /// In ru, this message translates to:
  /// **'Изучаю'**
  String get homeStatsLearning;

  /// Home: label under the all-time best streak, not a per-session value
  ///
  /// In ru, this message translates to:
  /// **'Лучший стрик'**
  String get homeStatsBestStreak;

  /// Home: caption on the deck that opens the study screen
  ///
  /// In ru, this message translates to:
  /// **'Начать изучение'**
  String get homeStartButton;

  /// Home: hint shown while all three numbers are zero
  ///
  /// In ru, this message translates to:
  /// **'50 слов ждут. Свайп решает всё'**
  String get homeFirstRunHint;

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

  /// Study: alert text over the emoji when a word reached the learned pool
  ///
  /// In ru, this message translates to:
  /// **'Слово выучено'**
  String get studyWordLearned;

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
