import 'package:flutter_test/flutter_test.dart';
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/ocr/seven_segment.dart';
import 'package:tension/scan/scan_tracker.dart';

RowEvidence _row(int? value, {int? weak}) => value != null
    ? RowEvidence(value: value, best: value, margin: 0.8, lead: 4)
    : weak != null
    ? RowEvidence(best: weak, reject: RowReject.lowMargin)
    : const RowEvidence(reject: RowReject.blank);

void main() {
  late ScanTracker tracker;
  late Duration now;
  late double x;
  setUp(() {
    tracker = ScanTracker();
    now = Duration.zero;
    x = 100;
  });

  ScanState feed(
    RowEvidence sys,
    RowEvidence dia,
    RowEvidence pulse, {
    int times = 1,
    bool moving = true,
  }) {
    late ScanState s;
    for (var i = 0; i < times; i++) {
      now += const Duration(milliseconds: 300);
      if (moving) x = x == 100 ? 120 : 100;
      s = tracker.add(
        now,
        DisplayReading(
          DisplayFrame(Offset(x, 100), const Offset(0, 120)),
          sys,
          dia,
          pulse,
        ),
      );
    }
    return s;
  }

  final a = (_row(136), _row(94), _row(73));
  final unclear = _row(null, weak: 73);

  test('three agreeing frames confirm all values', () {
    expect(feed(a.$1, a.$2, a.$3, times: 2).lockedCount, 0);
    final s = feed(a.$1, a.$2, a.$3);
    expect(s.complete, isTrue);
    expect(s.result, OcrResult.of(136, 94, 73));
  });

  test('values can come from different frames', () {
    var s = feed(a.$1, a.$2, unclear, times: 3);
    expect(s.lockedCount, 2);
    expect(s.complete, isFalse);
    expect(s.result, OcrResult.of(136, 94, null));
    s = feed(a.$1, _row(null, weak: 94), a.$3, times: 3);
    expect(s.complete, isTrue);
  });

  test('a still phone needs more frames', () {
    expect(feed(a.$1, a.$2, a.$3, times: 6, moving: false).lockedCount, 0);
    expect(feed(a.$1, a.$2, a.$3, times: 2, moving: false).complete, isTrue);
  });

  test('one disagreeing clear read blocks a value', () {
    feed(a.$1, a.$2, a.$3);
    feed(a.$1, _row(34), a.$3);
    final s = feed(a.$1, a.$2, a.$3, times: 3);
    expect(s.fields[0].locked, 136);
    expect(s.fields[1].locked, isNull);
  });

  test('unclear reads never confirm, and block when they disagree', () {
    expect(feed(a.$1, unclear, unclear, times: 8).lockedCount, 1);
    tracker.reset();
    for (var i = 0; i < 4; i++) {
      feed(a.$1, _row(84), a.$3);
      feed(a.$1, _row(null, weak: 94), a.$3);
    }
    expect(feed(a.$1, _row(null, weak: 94), a.$3).fields[1].locked, isNull);
  });

  test('random guesses from blurry frames do not block', () {
    for (final guess in [11, 77, 13, 70]) {
      feed(a.$1, a.$2, _row(null, weak: guess));
    }
    expect(feed(a.$1, a.$2, a.$3, times: 3).complete, isTrue);
  });

  test('a new measurement never mixes with the previous one', () {
    expect(feed(a.$1, a.$2, unclear, times: 3).lockedCount, 2);
    final b = (_row(128), _row(81), _row(66));
    feed(b.$1, b.$2, b.$3, times: 2);
    final s = feed(b.$1, b.$2, b.$3, times: 3);
    expect(s.result, OcrResult.of(128, 81, 66));
  });

  test('a single number on the display is not a measurement', () {
    final blank = _row(null);
    expect(feed(_row(150), blank, blank, times: 10).lockedCount, 0);
  });

  test('a blank display clears the scan', () {
    expect(feed(a.$1, a.$2, unclear, times: 3).lockedCount, 2);
    final blank = _row(null);
    expect(feed(blank, blank, blank, times: 3).lockedCount, 0);
  });

  test('losing the labels for long clears the scan', () {
    expect(feed(a.$1, a.$2, unclear, times: 3).lockedCount, 2);
    expect(tracker.add(now + const Duration(seconds: 1), null).lockedCount, 2);
    expect(tracker.add(now + const Duration(seconds: 4), null).lockedCount, 0);
  });

  test('SYS not above DIA is rejected', () {
    expect(feed(_row(80), _row(94), a.$3, times: 5).complete, isFalse);
  });
}
