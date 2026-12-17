import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/data/reading_repository.dart';
import 'package:tension/models/reading.dart';
import 'package:tension/ui/confirm_screen.dart';
import 'package:tension/ui/results_screen.dart';

import 'test_helpers.dart';

void main() {
  sqfliteFfiInit();
  setUpAll(() => initializeDateFormatting());

  late ReadingRepository repo;
  setUp(() async => repo = await openTestRepo());
  tearDown(() => repo.close());

  final now = DateTime.now();

  Future<void> seed() async {
    await repo.insert(
      reading(
        at: now.subtract(const Duration(days: 3)),
        sys: 110,
        dia: 74,
        pulse: 78,
      ),
    );
    await repo.insert(
      reading(
        at: now.subtract(const Duration(days: 2)),
        sys: 123,
        dia: 89,
        pulse: 66,
        arm: Arm.right,
        note: 'after coffee',
      ),
    );
    await repo.insert(
      reading(
        at: now.subtract(const Duration(hours: 5)),
        sys: 136,
        dia: 91,
        pulse: 73,
      ),
    );
    // Outside the default 30-day period.
    await repo.insert(
      reading(at: now.subtract(const Duration(days: 60)), sys: 150, dia: 100),
    );
  }

  Future<void> pump(WidgetTester tester, {Locale? locale}) async {
    useTallSurface(tester);
    await pumpTestApp(
      tester,
      repo: repo,
      locale: locale ?? const Locale('en'),
      home: const ResultsScreen(),
    );
  }

  testWidgets('renders chart, averages and list newest first', (tester) async {
    await seed();
    await pump(tester);

    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('Systolic'), findsOneWidget); // legend
    expect(find.text('Averages'), findsOneWidget);
    expect(find.text('3 readings'), findsOneWidget);
    // (110+123+136)/3 = 123, (74+89+91)/3 = 84.67 -> 85, (78+66+73)/3 = 72.33
    expect(find.text('123'), findsOneWidget);
    expect(find.text('85'), findsOneWidget);
    expect(find.text('72'), findsOneWidget);
    // Both arms present -> per-arm rows.
    expect(find.text('Left arm'), findsOneWidget);
    expect(find.text('Right arm'), findsOneWidget);

    final tiles = find.byType(ListTile);
    expect(tiles, findsNWidgets(3));
    final titles = tester
        .widgetList<ListTile>(tiles)
        .map((t) => (t.title! as Text).data)
        .toList();
    expect(titles, [
      '136/91 mmHg · Pulse 73/min',
      '123/89 mmHg · Pulse 66/min',
      '110/74 mmHg · Pulse 78/min',
    ]);
    expect(find.textContaining('after coffee'), findsOneWidget);
  });

  testWidgets('period chips change the readings shown', (tester) async {
    await seed();
    await pump(tester);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(4));
    await tester.tap(find.text('7 days'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(3));
  });

  testWidgets('single reading renders the chart', (tester) async {
    await repo.insert(reading(at: now.subtract(const Duration(hours: 1))));
    await pump(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('1 reading'), findsOneWidget);
    expect(find.text('Right arm'), findsNothing);
  });

  testWidgets('empty state and export snackbar', (tester) async {
    await pump(tester);
    expect(find.text('No readings for this period'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    await tester.tap(find.byKey(const Key('exportButton')));
    await tester.pump();
    expect(find.text('No readings to export for this period'), findsOneWidget);
  });

  testWidgets('tapping a reading opens it for editing; edits refresh list', (
    tester,
  ) async {
    await seed();
    await pump(tester);
    await tester.tap(find.text('123/89 mmHg · Pulse 66/min'));
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmScreen), findsOneWidget);
    expect(find.text('Edit reading'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sysField')), '124');
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmScreen), findsNothing);
    expect(find.text('124/89 mmHg · Pulse 66/min'), findsOneWidget);
  });

  testWidgets('French locale shows French labels', (tester) async {
    await seed();
    await pump(tester, locale: const Locale('fr'));
    expect(find.text('Résultats'), findsOneWidget);
    expect(find.text('Moyennes'), findsOneWidget);
    expect(find.text('Systolique'), findsOneWidget);
    expect(find.text('Diastolique'), findsOneWidget);
    expect(find.text('Pouls'), findsOneWidget);
    expect(find.text('30 jours'), findsOneWidget);
    expect(find.text('Bras gauche'), findsOneWidget);
    expect(find.text('3 mesures'), findsOneWidget);
    expect(find.text('136/91 mmHg · Pouls 73/min'), findsOneWidget);
    expect(find.byTooltip('Exporter en CSV'), findsOneWidget);
  });
}
