// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'TensioSnap';

  @override
  String get newMeasurement => 'Nouvelle mesure';

  @override
  String get results => 'Résultats';

  @override
  String get latestReading => 'Dernière mesure';

  @override
  String get noReadingsYet =>
      'Aucune mesure pour l\'instant. Prenez votre première mesure !';

  @override
  String get readingTheDisplay => 'Lecture de l\'écran…';

  @override
  String get systolic => 'Systolique';

  @override
  String get diastolic => 'Diastolique';

  @override
  String get pulse => 'Pouls';

  @override
  String get sysShort => 'SYS';

  @override
  String get diaShort => 'DIA';

  @override
  String get pulseShort => 'POULS';

  @override
  String get unitMmHg => 'mmHg';

  @override
  String get unitPerMin => '/min';

  @override
  String pulseValue(int value) {
    return 'Pouls $value/min';
  }

  @override
  String get arm => 'Bras';

  @override
  String get armLeft => 'Bras gauche';

  @override
  String get armRight => 'Bras droit';

  @override
  String get left => 'Gauche';

  @override
  String get right => 'Droit';

  @override
  String get dateTime => 'Date et heure';

  @override
  String get note => 'Note (facultative)';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get cancel => 'Annuler';

  @override
  String get newReadingTitle => 'Vérifier la mesure';

  @override
  String get editReadingTitle => 'Modifier la mesure';

  @override
  String get deleteConfirmTitle => 'Supprimer cette mesure ?';

  @override
  String get deleteConfirmBody => 'Cette action est irréversible.';

  @override
  String get ocrPartial => 'Vérifiez les valeurs';

  @override
  String get ocrNone =>
      'Impossible de lire l\'écran, veuillez saisir les valeurs';

  @override
  String get errorRequired => 'Obligatoire';

  @override
  String errorRange(int min, int max) {
    return 'Doit être entre $min et $max';
  }

  @override
  String get errorSysNotAboveDia =>
      'La systolique doit être supérieure à la diastolique';

  @override
  String errorGeneric(String error) {
    return 'Une erreur est survenue : $error';
  }

  @override
  String get readingSaved => 'Mesure enregistrée';

  @override
  String get readingDeleted => 'Mesure supprimée';

  @override
  String get period7d => '7 jours';

  @override
  String get period30d => '30 jours';

  @override
  String get period90d => '90 jours';

  @override
  String get periodAll => 'Tout';

  @override
  String get exportCsv => 'Exporter en CSV';

  @override
  String get nothingToExport => 'Aucune mesure à exporter pour cette période';

  @override
  String get averages => 'Moyennes';

  @override
  String readingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mesures',
      one: '1 mesure',
      zero: 'Aucune mesure',
    );
    return '$_temp0';
  }

  @override
  String get noReadingsForPeriod => 'Aucune mesure sur cette période';

  @override
  String get justNow => 'À l\'instant';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il y a $count minutes',
      one: 'Il y a 1 minute',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il y a $count heures',
      one: 'Il y a 1 heure',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il y a $count jours',
      one: 'Hier',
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
      'Visez le tensiomètre. SYS, DIA et PULSE doivent être visibles.';

  @override
  String get scanHoldHint => 'Ne bougez plus…';

  @override
  String get scanSlowHint =>
      'Toujours incomplet ? Changez un peu l\'angle pour éviter les reflets, ou saisissez les valeurs.';

  @override
  String scanContinue(int count) {
    return 'Continuer avec $count/3';
  }

  @override
  String get scanType => 'Saisir les valeurs';

  @override
  String get scanPhoto => 'Prendre une photo';

  @override
  String get scanLight => 'Lumière';

  @override
  String get scanDenied =>
      'TensioSnap n\'a pas accès à l\'appareil photo. Autorisez-le dans les réglages du téléphone, ou saisissez les valeurs.';

  @override
  String get scanUnavailable =>
      'L\'appareil photo n\'est pas disponible. Vous pouvez saisir les valeurs.';

  @override
  String get about => 'À propos et confidentialité';

  @override
  String get medicalNotice =>
      'TensioSnap est un carnet de suivi. L\'application ne mesure pas la tension : il vous faut un tensiomètre. Ce n\'est pas un dispositif médical et elle ne permet pas de diagnostiquer, traiter, guérir ou prévenir une maladie.\n\nComparez toujours les chiffres lus par l\'application avec ceux de votre tensiomètre. Pour tout avis médical, diagnostic ou traitement, consultez un professionnel de santé.';

  @override
  String get exportAll => 'Exporter toutes les mesures';

  @override
  String get importCsv => 'Importer un CSV';

  @override
  String get importAction => 'Importer';

  @override
  String get close => 'Fermer';

  @override
  String importNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles mesures à ajouter.',
      one: '1 nouvelle mesure à ajouter.',
      zero: 'Aucune nouvelle mesure dans ce fichier.',
    );
    return '$_temp0';
  }

  @override
  String importKnown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count mesures sont déjà dans l\'application et ne changeront pas.',
      one: '1 mesure est déjà dans l\'application et ne changera pas.',
    );
    return '$_temp0';
  }

  @override
  String importBad(int count, String lines) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes illisibles seront ignorées (lignes $lines).',
      one: '1 ligne illisible sera ignorée (ligne $lines).',
    );
    return '$_temp0';
  }

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mesures importées',
      one: '1 mesure importée',
    );
    return '$_temp0';
  }

  @override
  String get importNotAnExport =>
      'Ce fichier n\'est pas un export de TensioSnap.';
}
