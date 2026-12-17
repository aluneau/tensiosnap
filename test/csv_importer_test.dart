import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/data/csv_exporter.dart';
import 'package:tension/data/csv_importer.dart';
import 'package:tension/data/reading_repository.dart';
import 'package:tension/models/reading.dart';

Reading _r(DateTime at, {int sys = 123, Arm arm = Arm.left, String? note}) =>
    Reading(
      takenAt: at,
      systolic: sys,
      diastolic: 79,
      pulse: 66,
      arm: arm,
      note: note,
    );

void main() {
  sqfliteFfiInit();

  final samples = [
    _r(DateTime(2026, 12, 17, 8, 2)),
    _r(DateTime(2026, 7, 1, 23, 59, 59), sys: 110, arm: Arm.right),
    _r(DateTime(2026, 3, 2), note: 'café, "fort"; 2 tasses\nle matin'),
  ];

  test('reads back an export unchanged', () {
    final import = parseReadingsCsv(readingsToCsv(samples));
    expect(import.readings, samples);
    expect(import.badLines, isEmpty);
  });

  test('accepts a file saved again by a French spreadsheet', () {
    final import = parseReadingsCsv(
      '\uFEFFsystolic;diastolic;pulse;arm;datetime;note\n'
      '120;80;70;right;2026-12-17T08:02:00Z;"a;b"\n'
      ';;;;;\n',
    );
    expect(import.badLines, isEmpty);
    expect(import.readings, [
      Reading(
        takenAt: DateTime.utc(2026, 12, 17, 8, 2).toLocal(),
        systolic: 120,
        diastolic: 80,
        pulse: 70,
        arm: Arm.right,
        note: 'a;b',
      ),
    ]);
  });

  test('the time is the same instant in another time zone', () {
    final r = parseReadingsCsv(
      '$csvHeader\n2026-12-17T08:02:00-05:00,120,80,70,left,',
    ).readings.single;
    expect(r.takenAt.toUtc(), DateTime.utc(2026, 12, 17, 13, 2));
  });

  test('reports bad lines and keeps the others', () {
    const bad = [
      '17/12/2026 08:02,120,80,70,left,', // not an ISO date
      '2026-02-31T08:02:00Z,120,80,70,left,', // no such day
      '2026-12-17T25:02:00Z,120,80,70,left,',
      '2026-12-17T08:02:00Z,80,120,70,left,', // SYS below DIA
      '2026-12-17T08:02:00Z,120,80,700,left,',
      '2026-12-17T08:02:00Z,120,80,,left,',
      '2026-12-17T08:02:00Z,120,80,70,middle,',
      '2026-12-17T08:02:00Z,120',
    ];
    final import = parseReadingsCsv(
      [
        csvHeader,
        '2026-12-17T08:02:00Z,120,80,70,left,"two\nlines"',
        ...bad,
        '2026-12-17T09:02:00Z,121,80,70,left,',
      ].join('\r\n'),
    );
    expect(import.readings.map((r) => r.systolic), [120, 121]);
    // The note above takes two lines, so the first bad row is on line 4.
    expect(import.badLines, [for (var i = 0; i < bad.length; i++) 4 + i]);
  });

  test('refuses files that are not an export', () {
    for (final text in ['', 'hello', 'date,sys,dia\n1,2,3', '\x00\x01\x02']) {
      expect(
        () => parseReadingsCsv(text),
        throwsA(isA<NotAnExportException>()),
        reason: text,
      );
    }
  });

  test('importing twice adds nothing, despite stored milliseconds', () async {
    final repo = await ReadingRepository.create(
      databaseFactoryFfi,
      inMemoryDatabasePath,
    );
    addTearDown(repo.close);
    await repo.insert(_r(DateTime(2026, 12, 17, 8, 2, 5, 678), note: 'mine'));
    final exported = parseReadingsCsv(
      readingsToCsv([...await repo.getAll(), ...samples]),
    ).readings;

    final added = await repo.withoutDuplicates([...exported, ...exported]);
    expect(added, samples);
    await repo.insertAll(added);
    expect(await repo.getAll(), hasLength(4));
    expect(await repo.withoutDuplicates(exported), isEmpty);
    expect((await repo.latest())!.note, 'mine');
  });
}
