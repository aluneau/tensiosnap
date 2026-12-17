import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/data/reading_repository.dart';
import 'package:tension/models/reading.dart';

Reading _r(DateTime at, {int sys = 120, Arm arm = Arm.left, String? note}) =>
    Reading(
      takenAt: at,
      systolic: sys,
      diastolic: 80,
      pulse: 70,
      arm: arm,
      note: note,
    );

void main() {
  sqfliteFfiInit();
  late ReadingRepository repo;

  setUp(() async {
    repo = await ReadingRepository.create(
      databaseFactoryFfi,
      inMemoryDatabasePath,
    );
  });

  tearDown(() => repo.close());

  test('starts empty', () async {
    expect(await repo.getAll(), isEmpty);
    expect(await repo.latest(), isNull);
  });

  test('insert assigns id and round-trips all fields', () async {
    final at = DateTime(2026, 12, 17, 8, 2, 30);
    final saved = await repo.insert(
      _r(at, sys: 136, arm: Arm.right, note: 'after "coffee", ok'),
    );
    expect(saved.id, isNotNull);
    final all = await repo.getAll();
    expect(all, [saved]);
    expect(all.single.takenAt, at);
    expect(all.single.arm, Arm.right);
    expect(all.single.note, 'after "coffee", ok');
  });

  test('null note round-trips', () async {
    final saved = await repo.insert(_r(DateTime(2026, 1, 1)));
    expect((await repo.getAll()).single.note, isNull);
    expect(saved.note, isNull);
  });

  test('update changes the stored row', () async {
    final saved = await repo.insert(_r(DateTime(2026, 1, 1)));
    final changed = saved.copyWith(systolic: 140, note: 'edited');
    expect(await repo.update(changed), 1);
    expect(await repo.getAll(), [changed]);
  });

  test('update without id throws', () async {
    expect(() => repo.update(_r(DateTime(2026))), throwsArgumentError);
  });

  test('delete removes only the given row', () async {
    final a = await repo.insert(_r(DateTime(2026, 1, 1)));
    final b = await repo.insert(_r(DateTime(2026, 1, 2)));
    expect(await repo.delete(a.id!), 1);
    expect(await repo.getAll(), [b]);
    expect(await repo.delete(a.id!), 0);
  });

  test(
    'getAll is ordered by takenAt ascending regardless of insert order',
    () async {
      final d3 = await repo.insert(_r(DateTime(2026, 3, 1)));
      final d1 = await repo.insert(_r(DateTime(2026, 1, 1)));
      final d2 = await repo.insert(_r(DateTime(2026, 2, 1)));
      expect(await repo.getAll(), [d1, d2, d3]);
    },
  );

  test('getBetween is inclusive, ordered, and supports null from', () async {
    final jan = await repo.insert(_r(DateTime(2026, 1, 15)));
    final mar = await repo.insert(_r(DateTime(2026, 3, 1)));
    final feb = await repo.insert(_r(DateTime(2026, 2, 10)));
    final apr = await repo.insert(_r(DateTime(2026, 4, 20)));

    expect(await repo.getBetween(DateTime(2026, 2, 10), DateTime(2026, 3, 1)), [
      feb,
      mar,
    ]);
    expect(
      await repo.getBetween(DateTime(2026, 2, 1), DateTime(2026, 12, 31)),
      [feb, mar, apr],
    );
    expect(await repo.getBetween(null, DateTime(2026, 3, 1)), [jan, feb, mar]);
    expect(
      await repo.getBetween(DateTime(2027, 1, 1), DateTime(2027, 2, 1)),
      isEmpty,
    );
  });

  test('latest returns the most recent by takenAt', () async {
    await repo.insert(_r(DateTime(2026, 1, 1)));
    final newest = await repo.insert(_r(DateTime(2026, 6, 1), sys: 150));
    await repo.insert(_r(DateTime(2026, 3, 1)));
    expect(await repo.latest(), newest);
  });

  test('Reading.copyWith can clear nullable fields', () {
    final r = Reading(
      id: 3,
      takenAt: DateTime(2026),
      systolic: 1,
      diastolic: 2,
      pulse: 3,
      arm: Arm.left,
      note: 'x',
    );
    expect(r.copyWith(note: null).note, isNull);
    expect(r.copyWith(id: null).id, isNull);
    expect(r.copyWith(pulse: 9).note, 'x');
    expect(Reading.fromMap(r.toMap()), r);
  });
}
