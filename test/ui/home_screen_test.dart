import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/data/reading_repository.dart';
import 'package:tension/models/reading.dart';
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/ui/confirm_screen.dart';
import 'package:tension/ui/home_screen.dart';
import 'package:tension/ui/results_screen.dart';

import 'test_helpers.dart';

void main() {
  sqfliteFfiInit();
  setUpAll(() => initializeDateFormatting());

  late ReadingRepository repo;
  setUp(() async => repo = await openTestRepo());
  tearDown(() => repo.close());

  testWidgets('empty state, then latest reading after a measurement', (
    tester,
  ) async {
    final scanner = FakeScanner(
      const OcrResult(
        systolic: 123,
        diastolic: 89,
        pulse: 66,
        confidence: OcrConfidence.high,
      ),
    );
    final picker = FakeImagePicker('/nonexistent/photo.jpg');
    useTallSurface(tester);
    await pumpTestApp(
      tester,
      repo: repo,
      scanner: scanner,
      picker: picker,
      home: const HomeScreen(),
    );
    expect(
      find.text('No readings yet. Take your first measurement!'),
      findsOneWidget,
    );

    await tester.tap(find.text('New measurement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();
    expect(scanner.scannedPaths, ['/nonexistent/photo.jpg']);
    expect(find.byType(ConfirmScreen), findsOneWidget);
    expect(find.text('123'), findsOneWidget);

    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('123/89'), findsOneWidget);
    expect(find.text('Pulse 66/min'), findsOneWidget);
    expect(find.textContaining('Left arm'), findsOneWidget);
    expect((await repo.getAll()).single.arm, Arm.left);
  });

  testWidgets('cancelling the camera does nothing', (tester) async {
    final scanner = FakeScanner(const OcrResult.empty());
    final picker = FakeImagePicker(null);
    await pumpTestApp(
      tester,
      repo: repo,
      scanner: scanner,
      picker: picker,
      home: const HomeScreen(),
    );
    await tester.tap(find.text('New measurement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();
    expect(picker.calls, 1);
    expect(scanner.scannedPaths, isEmpty);
    expect(find.byType(ConfirmScreen), findsNothing);
  });

  testWidgets('results button opens the results screen', (tester) async {
    await pumpTestApp(tester, repo: repo, home: const HomeScreen());
    await tester.tap(find.text('Results'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultsScreen), findsOneWidget);
  });

  testWidgets('French locale', (tester) async {
    await pumpTestApp(
      tester,
      repo: repo,
      locale: const Locale('fr'),
      home: const HomeScreen(),
    );
    expect(find.text('Nouvelle mesure'), findsOneWidget);
    expect(find.text('Résultats'), findsOneWidget);
  });
}
