import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// Application title
  ///
  /// In en, this message translates to:
  /// **'TensioSnap'**
  String get appTitle;

  /// No description provided for @newMeasurement.
  ///
  /// In en, this message translates to:
  /// **'New measurement'**
  String get newMeasurement;

  /// No description provided for @results.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get results;

  /// No description provided for @latestReading.
  ///
  /// In en, this message translates to:
  /// **'Latest reading'**
  String get latestReading;

  /// No description provided for @noReadingsYet.
  ///
  /// In en, this message translates to:
  /// **'No readings yet. Take your first measurement!'**
  String get noReadingsYet;

  /// No description provided for @readingTheDisplay.
  ///
  /// In en, this message translates to:
  /// **'Reading the display…'**
  String get readingTheDisplay;

  /// No description provided for @systolic.
  ///
  /// In en, this message translates to:
  /// **'Systolic'**
  String get systolic;

  /// No description provided for @diastolic.
  ///
  /// In en, this message translates to:
  /// **'Diastolic'**
  String get diastolic;

  /// No description provided for @pulse.
  ///
  /// In en, this message translates to:
  /// **'Pulse'**
  String get pulse;

  /// No description provided for @sysShort.
  ///
  /// In en, this message translates to:
  /// **'SYS'**
  String get sysShort;

  /// No description provided for @diaShort.
  ///
  /// In en, this message translates to:
  /// **'DIA'**
  String get diaShort;

  /// No description provided for @pulseShort.
  ///
  /// In en, this message translates to:
  /// **'PULSE'**
  String get pulseShort;

  /// No description provided for @unitMmHg.
  ///
  /// In en, this message translates to:
  /// **'mmHg'**
  String get unitMmHg;

  /// No description provided for @unitPerMin.
  ///
  /// In en, this message translates to:
  /// **'/min'**
  String get unitPerMin;

  /// No description provided for @pulseValue.
  ///
  /// In en, this message translates to:
  /// **'Pulse {value}/min'**
  String pulseValue(int value);

  /// No description provided for @arm.
  ///
  /// In en, this message translates to:
  /// **'Arm'**
  String get arm;

  /// No description provided for @armLeft.
  ///
  /// In en, this message translates to:
  /// **'Left arm'**
  String get armLeft;

  /// No description provided for @armRight.
  ///
  /// In en, this message translates to:
  /// **'Right arm'**
  String get armRight;

  /// No description provided for @left.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get left;

  /// No description provided for @right.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get right;

  /// No description provided for @dateTime.
  ///
  /// In en, this message translates to:
  /// **'Date & time'**
  String get dateTime;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get note;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @newReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the measurement'**
  String get newReadingTitle;

  /// No description provided for @editReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit reading'**
  String get editReadingTitle;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this reading?'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteConfirmBody;

  /// No description provided for @ocrPartial.
  ///
  /// In en, this message translates to:
  /// **'Check the values'**
  String get ocrPartial;

  /// No description provided for @ocrNone.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the display, please type the values'**
  String get ocrNone;

  /// No description provided for @errorRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get errorRequired;

  /// No description provided for @errorRange.
  ///
  /// In en, this message translates to:
  /// **'Must be between {min} and {max}'**
  String errorRange(int min, int max);

  /// No description provided for @errorSysNotAboveDia.
  ///
  /// In en, this message translates to:
  /// **'Systolic must be higher than diastolic'**
  String get errorSysNotAboveDia;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong: {error}'**
  String errorGeneric(String error);

  /// No description provided for @readingSaved.
  ///
  /// In en, this message translates to:
  /// **'Reading saved'**
  String get readingSaved;

  /// No description provided for @readingDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reading deleted'**
  String get readingDeleted;

  /// No description provided for @period7d.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get period7d;

  /// No description provided for @period30d.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get period30d;

  /// No description provided for @period90d.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get period90d;

  /// No description provided for @periodAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get periodAll;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @nothingToExport.
  ///
  /// In en, this message translates to:
  /// **'No readings to export for this period'**
  String get nothingToExport;

  /// No description provided for @averages.
  ///
  /// In en, this message translates to:
  /// **'Averages'**
  String get averages;

  /// No description provided for @readingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No readings} =1{1 reading} other{{count} readings}}'**
  String readingsCount(int count);

  /// No description provided for @noReadingsForPeriod.
  ///
  /// In en, this message translates to:
  /// **'No readings for this period'**
  String get noReadingsForPeriod;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String minutesAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String hoursAgo(int count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Yesterday} other{{count} days ago}}'**
  String daysAgo(int count);

  /// No description provided for @scanCount.
  ///
  /// In en, this message translates to:
  /// **'{count}/3'**
  String scanCount(int count);

  /// No description provided for @scanCountOk.
  ///
  /// In en, this message translates to:
  /// **'3/3 OK'**
  String get scanCountOk;

  /// No description provided for @scanAimHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the monitor. SYS, DIA and PULSE must be visible.'**
  String get scanAimHint;

  /// No description provided for @scanHoldHint.
  ///
  /// In en, this message translates to:
  /// **'Hold steady…'**
  String get scanHoldHint;

  /// No description provided for @scanSlowHint.
  ///
  /// In en, this message translates to:
  /// **'Still not complete? Change the angle a little to avoid reflections, or type the values.'**
  String get scanSlowHint;

  /// No description provided for @scanContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with {count}/3'**
  String scanContinue(int count);

  /// No description provided for @scanType.
  ///
  /// In en, this message translates to:
  /// **'Type the values'**
  String get scanType;

  /// No description provided for @scanPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get scanPhoto;

  /// No description provided for @scanLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get scanLight;

  /// No description provided for @scanDenied.
  ///
  /// In en, this message translates to:
  /// **'TensioSnap may not use the camera. Allow it in the phone\'s settings, or type the values.'**
  String get scanDenied;

  /// No description provided for @scanUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The camera is not available. You can type the values.'**
  String get scanUnavailable;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About and privacy'**
  String get about;

  /// No description provided for @medicalNotice.
  ///
  /// In en, this message translates to:
  /// **'TensioSnap is a logbook. It does not measure blood pressure: you need a blood-pressure monitor. It is not a medical device and does not diagnose, treat, cure or prevent any medical condition.\n\nAlways compare the numbers read by the app with those on your monitor. Ask a healthcare professional for any medical advice, diagnosis or treatment.'**
  String get medicalNotice;

  /// No description provided for @exportAll.
  ///
  /// In en, this message translates to:
  /// **'Export all readings'**
  String get exportAll;

  /// No description provided for @importCsv.
  ///
  /// In en, this message translates to:
  /// **'Import from CSV'**
  String get importCsv;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @importNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new readings in this file.} =1{1 new reading to add.} other{{count} new readings to add.}}'**
  String importNew(int count);

  /// No description provided for @importKnown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reading is already in the app and will be left as is.} other{{count} readings are already in the app and will be left as is.}}'**
  String importKnown(int count);

  /// No description provided for @importBad.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 line cannot be read and will be skipped (line {lines}).} other{{count} lines cannot be read and will be skipped (lines {lines}).}}'**
  String importBad(int count, String lines);

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reading imported} other{{count} readings imported}}'**
  String importDone(int count);

  /// No description provided for @importNotAnExport.
  ///
  /// In en, this message translates to:
  /// **'This file is not a TensioSnap export.'**
  String get importNotAnExport;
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
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
