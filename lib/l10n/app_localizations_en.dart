// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TensioSnap';

  @override
  String get newMeasurement => 'New measurement';

  @override
  String get results => 'Results';

  @override
  String get latestReading => 'Latest reading';

  @override
  String get noReadingsYet => 'No readings yet. Take your first measurement!';

  @override
  String get readingTheDisplay => 'Reading the display…';

  @override
  String get systolic => 'Systolic';

  @override
  String get diastolic => 'Diastolic';

  @override
  String get pulse => 'Pulse';

  @override
  String get sysShort => 'SYS';

  @override
  String get diaShort => 'DIA';

  @override
  String get pulseShort => 'PULSE';

  @override
  String get unitMmHg => 'mmHg';

  @override
  String get unitPerMin => '/min';

  @override
  String pulseValue(int value) {
    return 'Pulse $value/min';
  }

  @override
  String get arm => 'Arm';

  @override
  String get armLeft => 'Left arm';

  @override
  String get armRight => 'Right arm';

  @override
  String get left => 'Left';

  @override
  String get right => 'Right';

  @override
  String get dateTime => 'Date & time';

  @override
  String get note => 'Note (optional)';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get newReadingTitle => 'Check the measurement';

  @override
  String get editReadingTitle => 'Edit reading';

  @override
  String get deleteConfirmTitle => 'Delete this reading?';

  @override
  String get deleteConfirmBody => 'This cannot be undone.';

  @override
  String get ocrPartial => 'Check the values';

  @override
  String get ocrNone => 'Couldn\'t read the display, please type the values';

  @override
  String get errorRequired => 'Required';

  @override
  String errorRange(int min, int max) {
    return 'Must be between $min and $max';
  }

  @override
  String get errorSysNotAboveDia => 'Systolic must be higher than diastolic';

  @override
  String errorGeneric(String error) {
    return 'Something went wrong: $error';
  }

  @override
  String get readingSaved => 'Reading saved';

  @override
  String get readingDeleted => 'Reading deleted';

  @override
  String get period7d => '7 days';

  @override
  String get period30d => '30 days';

  @override
  String get period90d => '90 days';

  @override
  String get periodAll => 'All';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get nothingToExport => 'No readings to export for this period';

  @override
  String get averages => 'Averages';

  @override
  String readingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count readings',
      one: '1 reading',
      zero: 'No readings',
    );
    return '$_temp0';
  }

  @override
  String get noReadingsForPeriod => 'No readings for this period';

  @override
  String get justNow => 'Just now';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: 'Yesterday',
    );
    return '$_temp0';
  }

  @override
  String scanCount(int count) {
    return '$count/3';
  }

  @override
  String get scanCountOk => '3/3 OK';

  @override
  String get scanAimHint =>
      'Point the camera at the monitor. SYS, DIA and PULSE must be visible.';

  @override
  String get scanHoldHint => 'Hold steady…';

  @override
  String get scanSlowHint =>
      'Still not complete? Change the angle a little to avoid reflections, or type the values.';

  @override
  String scanContinue(int count) {
    return 'Continue with $count/3';
  }

  @override
  String get scanType => 'Type the values';

  @override
  String get scanPhoto => 'Take a photo';

  @override
  String get scanLight => 'Light';

  @override
  String get scanDenied =>
      'TensioSnap may not use the camera. Allow it in the phone\'s settings, or type the values.';

  @override
  String get scanUnavailable =>
      'The camera is not available. You can type the values.';

  @override
  String get about => 'About and privacy';

  @override
  String get medicalNotice =>
      'TensioSnap is a logbook. It does not measure blood pressure: you need a blood-pressure monitor. It is not a medical device and does not diagnose, treat, cure or prevent any medical condition.\n\nAlways compare the numbers read by the app with those on your monitor. Ask a healthcare professional for any medical advice, diagnosis or treatment.';

  @override
  String get exportAll => 'Export all readings';

  @override
  String get importCsv => 'Import from CSV';

  @override
  String get importAction => 'Import';

  @override
  String get close => 'Close';

  @override
  String importNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new readings to add.',
      one: '1 new reading to add.',
      zero: 'No new readings in this file.',
    );
    return '$_temp0';
  }

  @override
  String importKnown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count readings are already in the app and will be left as is.',
      one: '1 reading is already in the app and will be left as is.',
    );
    return '$_temp0';
  }

  @override
  String importBad(int count, String lines) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines cannot be read and will be skipped (lines $lines).',
      one: '1 line cannot be read and will be skipped (line $lines).',
    );
    return '$_temp0';
  }

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count readings imported',
      one: '1 reading imported',
    );
    return '$_temp0';
  }

  @override
  String get importNotAnExport => 'This file is not a TensioSnap export.';
}
