import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/data/csv_exporter.dart';
import 'package:tension/data/reading_repository.dart';
import 'package:tension/state/providers.dart';
import 'package:tension/ui/results_screen.dart';

import 'test_helpers.dart';

void main() {
  sqfliteFfiInit();
  setUpAll(() => initializeDateFormatting());

  late ReadingRepository repo;
  setUp(() async => repo = await openTestRepo());
  tearDown(() => repo.close());

  Future<void> import(
    WidgetTester tester,
    String? content, {
    String locale = 'en',
  }) async {
    useTallSurface(tester);
    await pumpTestApp(
      tester,
      repo: repo,
      locale: Locale(locale),
      home: ProviderScope(
        overrides: [
          filePickerProvider.overrideWithValue(
            () async =>
                content == null ? null : XFile.fromData(utf8.encode(content)),
          ),
        ],
        child: const ResultsScreen(),
      ),
    );
    await tester.tap(find.byKey(const Key('moreButton')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(locale == 'fr' ? 'Importer un CSV' : 'Import from CSV'),
    );
    await tester.pumpAndSettle();
  }

  final old = reading(at: DateTime(2025, 3, 4, 8), sys: 118);
  final known = reading(at: DateTime(2026, 1, 2, 9), sys: 125);

  testWidgets('shows a summary, then adds only the new readings', (
    tester,
  ) async {
    await repo.insert(known);
    await import(tester, '${readingsToCsv([old, known])}oops,1,2,3,left,\r\n');

    expect(find.textContaining('1 new reading to add.'), findsOneWidget);
    expect(find.textContaining('already in the app'), findsOneWidget);
    expect(find.textContaining('(line 4)'), findsOneWidget);
    expect(await repo.getAll(), hasLength(1));

    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(await repo.getAll(), hasLength(2));
    expect(find.text('1 reading imported'), findsOneWidget);
    // Visible at once, although older than the default 30 days.
    expect(find.textContaining('118/80'), findsWidgets);
  });

  testWidgets('cancelling adds nothing', (tester) async {
    await import(tester, readingsToCsv([old]), locale: 'fr');
    expect(find.textContaining('1 nouvelle mesure'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(await repo.getAll(), isEmpty);
  });

  testWidgets('another file is refused', (tester) async {
    await import(tester, 'name,price\nbread,2');
    expect(find.text('This file is not a TensioSnap export.'), findsOneWidget);
  });

  testWidgets('choosing no file does nothing', (tester) async {
    await import(tester, null);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });
}
