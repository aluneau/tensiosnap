import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/data/reading_repository.dart';
import 'package:tension/models/reading.dart';
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/state/providers.dart';
import 'package:tension/ui/confirm_screen.dart';

import 'test_helpers.dart';

void main() {
  sqfliteFfiInit();
  setUpAll(() => initializeDateFormatting());

  late ReadingRepository repo;
  setUp(() async => repo = await openTestRepo());
  tearDown(() => repo.close());

  Future<void> pumpNew(
    WidgetTester tester,
    OcrResult ocr, {
    Arm arm = Arm.left,
    Locale locale = const Locale('en'),
  }) async {
    useTallSurface(tester);
    await pumpTestApp(
      tester,
      repo: repo,
      locale: locale,
      pushed: true,
      home: ConfirmScreen(ocrResult: ocr, initialArm: arm),
    );
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('prefills values from OCR without a banner when confident', (
    tester,
  ) async {
    await pumpNew(
      tester,
      const OcrResult(
        systolic: 123,
        diastolic: 89,
        pulse: 66,
        confidence: OcrConfidence.high,
      ),
    );
    expect(find.text('123'), findsOneWidget);
    expect(find.text('89'), findsOneWidget);
    expect(find.text('66'), findsOneWidget);
    expect(find.byKey(const Key('ocrBanner')), findsNothing);
  });

  testWidgets('shows "check the values" banner for partial confidence', (
    tester,
  ) async {
    await pumpNew(
      tester,
      const OcrResult(systolic: 123, confidence: OcrConfidence.partial),
    );
    expect(find.text('Check the values'), findsOneWidget);
  });

  testWidgets('shows "couldn\'t read" banner when nothing was read', (
    tester,
  ) async {
    await pumpNew(tester, const OcrResult.empty());
    expect(
      find.text("Couldn't read the display, please type the values"),
      findsOneWidget,
    );
  });

  testWidgets('SYS <= DIA shows an error and does not save', (tester) async {
    await pumpNew(
      tester,
      const OcrResult(
        systolic: 80,
        diastolic: 90,
        pulse: 70,
        confidence: OcrConfidence.high,
      ),
    );
    await tapSave(tester);
    expect(find.text('Systolic must be higher than diastolic'), findsOneWidget);
    expect(await repo.getAll(), isEmpty);
    expect(find.byType(ConfirmScreen), findsOneWidget);
  });

  testWidgets('out-of-range and missing values show errors', (tester) async {
    await pumpNew(tester, const OcrResult.empty());
    await tester.enterText(find.byKey(const Key('sysField')), '300');
    await tester.enterText(find.byKey(const Key('diaField')), '20');
    await tapSave(tester);
    expect(find.text('Must be between 60 and 260'), findsOneWidget);
    expect(find.text('Must be between 30 and 160'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget); // pulse
    expect(await repo.getAll(), isEmpty);
  });

  testWidgets('save inserts the reading, remembers the arm and pops', (
    tester,
  ) async {
    await pumpNew(
      tester,
      const OcrResult(
        systolic: 136,
        diastolic: 9,
        confidence: OcrConfidence.partial,
      ),
    );
    await tester.enterText(find.byKey(const Key('diaField')), '91');
    await tester.enterText(find.byKey(const Key('pulseField')), '73');
    await tester.tap(find.text('Right'));
    await tester.enterText(
      find.byKey(const Key('noteField')),
      '  after coffee ',
    );
    await tapSave(tester);

    expect(find.byType(ConfirmScreen), findsNothing);
    expect(find.text('Reading saved'), findsOneWidget);
    final all = await repo.getAll();
    expect(all, hasLength(1));
    final r = all.single;
    expect(r.id, isNotNull);
    expect(r.systolic, 136);
    expect(r.diastolic, 91);
    expect(r.pulse, 73);
    expect(r.arm, Arm.right);
    expect(r.note, 'after coffee');
    expect(DateTime.now().difference(r.takenAt).inMinutes.abs(), lessThan(2));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LastArmNotifier.prefsKey), 'right');
  });

  testWidgets('edit mode updates the existing reading', (tester) async {
    final saved = await repo.insert(
      reading(at: DateTime(2026, 12, 1, 8, 30), sys: 120, note: 'x'),
    );
    useTallSurface(tester);
    await pumpTestApp(
      tester,
      repo: repo,
      pushed: true,
      home: ConfirmScreen.edit(reading: saved),
    );
    expect(find.text('Edit reading'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sysField')), '125');
    await tester.enterText(find.byKey(const Key('noteField')), '');
    await tapSave(tester);

    final all = await repo.getAll();
    expect(all.single, saved.copyWith(systolic: 125, note: null));
  });

  testWidgets('edit mode delete asks for confirmation', (tester) async {
    final saved = await repo.insert(reading(at: DateTime(2026, 12, 1, 8)));
    useTallSurface(tester);
    await pumpTestApp(
      tester,
      repo: repo,
      pushed: true,
      home: ConfirmScreen.edit(reading: saved),
    );
    await tester.tap(find.byKey(const Key('delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this reading?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await repo.getAll(), hasLength(1));

    await tester.tap(find.byKey(const Key('delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(await repo.getAll(), isEmpty);
    expect(find.byType(ConfirmScreen), findsNothing);
  });

  testWidgets('French locale shows French labels and errors', (tester) async {
    await pumpNew(
      tester,
      const OcrResult(
        systolic: 80,
        diastolic: 90,
        pulse: 70,
        confidence: OcrConfidence.partial,
      ),
      locale: const Locale('fr'),
    );
    expect(find.text('Vérifier la mesure'), findsOneWidget);
    expect(find.text('Vérifiez les valeurs'), findsOneWidget);
    expect(find.text('Systolique'), findsOneWidget);
    expect(find.text('Diastolique'), findsOneWidget);
    expect(find.text('Pouls'), findsOneWidget);
    expect(find.text('Gauche'), findsOneWidget);
    expect(find.text('Droit'), findsOneWidget);
    expect(find.text('Enregistrer'), findsOneWidget);
    await tapSave(tester);
    expect(
      find.text('La systolique doit être supérieure à la diastolique'),
      findsOneWidget,
    );
  });
}
