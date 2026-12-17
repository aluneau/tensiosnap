import 'package:flutter_test/flutter_test.dart';
import 'package:tension/data/csv_exporter.dart';
import 'package:tension/models/reading.dart';

Reading _r({
  DateTime? takenAt,
  int sys = 123,
  int dia = 89,
  int pulse = 66,
  Arm arm = Arm.left,
  String? note,
}) => Reading(
  takenAt: takenAt ?? DateTime(2026, 12, 17, 8, 2),
  systolic: sys,
  diastolic: dia,
  pulse: pulse,
  arm: arm,
  note: note,
);

List<String> _lines(String csv) {
  expect(csv.endsWith('\r\n'), isTrue);
  return csv.substring(0, csv.length - 2).split('\r\n');
}

void main() {
  group('readingsToCsv', () {
    test('empty list produces header only', () {
      expect(
        readingsToCsv([]),
        'datetime,systolic,diastolic,pulse,arm,note\r\n',
      );
    });

    test('writes one row per reading in given order', () {
      final csv = readingsToCsv([
        _r(note: 'after coffee'),
        _r(
          takenAt: DateTime(2026, 12, 18, 21, 30, 5),
          sys: 110,
          dia: 74,
          pulse: 78,
          arm: Arm.right,
        ),
      ]);
      final lines = _lines(csv);
      expect(lines, hasLength(3));
      expect(lines[0], 'datetime,systolic,diastolic,pulse,arm,note');
      final off1 = formatUtcOffset(DateTime(2026, 12, 17, 8, 2).timeZoneOffset);
      final off2 = formatUtcOffset(
        DateTime(2026, 12, 18, 21, 30, 5).timeZoneOffset,
      );
      expect(lines[1], '2026-12-17T08:02:00$off1,123,89,66,left,after coffee');
      expect(lines[2], '2026-12-18T21:30:05$off2,110,74,78,right,');
    });

    test('null and empty note give an empty last field', () {
      final lines = _lines(readingsToCsv([_r(), _r(note: '')]));
      expect(lines[1], endsWith(',left,'));
      expect(lines[2], endsWith(',left,'));
    });

    test('quotes notes containing commas', () {
      final lines = _lines(readingsToCsv([_r(note: 'tired, stressed')]));
      expect(lines[1], endsWith(',left,"tired, stressed"'));
    });

    test('quotes and doubles embedded double quotes', () {
      final lines = _lines(readingsToCsv([_r(note: 'said "ouch"')]));
      expect(lines[1], endsWith(',left,"said ""ouch"""'));
    });

    test('quotes notes containing newlines', () {
      final csv = readingsToCsv([_r(note: 'line1\nline2')]);
      expect(csv, endsWith(',left,"line1\nline2"\r\n'));
    });

    test('plain note is not quoted', () {
      final lines = _lines(readingsToCsv([_r(note: 'morning')]));
      expect(lines[1], endsWith(',left,morning'));
    });
  });

  group('formatIso8601WithOffset', () {
    test('matches ISO 8601 with offset', () {
      final s = formatIso8601WithOffset(DateTime(2026, 1, 2, 3, 4, 5));
      expect(s, matches(RegExp(r'^2026-01-02T03:04:05[+-]\d\d:\d\d$')));
    });

    test('offset matches local timezone', () {
      final dt = DateTime(2026, 7, 1, 12);
      expect(
        formatIso8601WithOffset(dt),
        '2026-07-01T12:00:00${formatUtcOffset(dt.timeZoneOffset)}',
      );
    });

    test('UTC input is converted to local time', () {
      final utc = DateTime.utc(2026, 12, 17, 7, 2);
      final local = utc.toLocal();
      final s = formatIso8601WithOffset(utc);
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      expect(s, contains('T$hh:$mm:00'));
      expect(s, endsWith(formatUtcOffset(local.timeZoneOffset)));
      expect(DateTime.parse(s).toUtc(), utc);
    });
  });

  group('formatUtcOffset', () {
    test('positive, negative, zero and half-hour offsets', () {
      expect(formatUtcOffset(const Duration(hours: 1)), '+01:00');
      expect(formatUtcOffset(Duration.zero), '+00:00');
      expect(formatUtcOffset(const Duration(hours: -5)), '-05:00');
      expect(formatUtcOffset(const Duration(hours: 5, minutes: 30)), '+05:30');
      expect(
        formatUtcOffset(const Duration(hours: -3, minutes: -30)),
        '-03:30',
      );
      expect(formatUtcOffset(const Duration(hours: 12, minutes: 45)), '+12:45');
    });
  });

  test('csvFileName', () {
    expect(
      csvFileName(DateTime(2026, 12, 7, 23, 59)),
      'tension_2026-12-07.csv',
    );
  });
}
