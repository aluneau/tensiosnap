// Draws the monitor's display and decodes it, to cover every digit.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/ocr/seven_segment.dart';

const _lit = {
  '0': 'abcdef', '1': 'bc', '2': 'abged', '3': 'abgcd', '4': 'fgbc', //
  '5': 'afgcd', '6': 'afgedc', '7': 'fabc', '8': 'abcdefg', '9': 'abcdfg',
};

const _unit = 200.0, _x0 = 100.0, _y0 = 200.0;

img.Image _draw(String sys, String dia, String pulse) {
  final im = img.Image(width: 800, height: 900);
  img.fill(im, color: img.ColorRgb8(170, 165, 150));
  void row(String text, double cy, double h, double w, double pitch) {
    for (var i = 0; i < text.length; i++) {
      final right = _x0 + 2.25 * _unit - (text.length - 1 - i) * pitch * _unit;
      final l = right - w * _unit, t = _y0 + (cy - h / 2) * _unit;
      final ww = w * _unit, hh = h * _unit, s = 0.2 * ww, gap = 3.0;
      void bar(double x1, double y1, double x2, double y2) => img.fillRect(
        im,
        x1: x1.round(),
        y1: y1.round(),
        x2: x2.round(),
        y2: y2.round(),
        color: img.ColorRgb8(50, 50, 48),
      );
      final r = l + ww, m = t + hh / 2, b = t + hh;
      for (final seg in _lit[text[i]]!.split('')) {
        switch (seg) {
          case 'a':
            bar(l + s + gap, t, r - s - gap, t + s);
          case 'b':
            bar(r - s, t + gap, r, m - gap);
          case 'c':
            bar(r - s, m + gap, r, b - gap);
          case 'd':
            bar(l + s + gap, b - s, r - s - gap, b);
          case 'e':
            bar(l, m + gap, l + s, b - gap);
          case 'f':
            bar(l, t + gap, l + s, m - gap);
          case 'g':
            bar(l + s + gap, m - s / 2, r - s - gap, m + s / 2);
        }
      }
    }
  }

  row(sys, 0.31, 0.83, 0.455, 0.615);
  row(dia, 1.32, 0.83, 0.455, 0.615);
  row(pulse, 2.21, 0.61, 0.33, 0.445);
  return im;
}

OcrElement _label(String text, int row) => OcrElement(
  text: text,
  box: Rect.fromLTWH(_x0, _y0 + row * _unit - 20, 90, 40),
);

final _labels = [_label('SYS', 0), _label('DIA', 1), _label('PULSE', 2)];

void main() {
  for (final (sys, dia, pulse) in const [
    (110, 74, 78),
    (155, 95, 55),
    (165, 105, 115),
    (98, 56, 60),
    (204, 123, 49),
    (187, 100, 132),
    (111, 71, 101),
  ]) {
    test('reads $sys/$dia/$pulse', () {
      final r = readSevenSegment(_draw('$sys', '$dia', '$pulse'), _labels)!;
      expect((r.systolic, r.diastolic, r.pulse), (sys, dia, pulse));
      expect(r.confidence, OcrConfidence.high);
    });
  }

  test('works when one label was not recognised', () {
    final photo = _draw('136', '94', '73');
    for (var skip = 0; skip < 3; skip++) {
      final r = readSevenSegment(photo, [..._labels]..removeAt(skip))!;
      expect((r.systolic, r.diastolic, r.pulse), (136, 94, 73));
    }
  });

  test('never misreads when the labels are off by a few pixels', () {
    var complete = 0, runs = 0;
    for (final (sys, dia, pulse) in const [
      (136, 94, 73),
      (165, 89, 58),
      (128, 69, 96),
      (170, 103, 110),
    ]) {
      final photo = _draw('$sys', '$dia', '$pulse');
      for (final dx in const [-16.0, 0.0, 16.0]) {
        for (final dy in const [-16.0, 0.0, 16.0]) {
          for (final tilt in const [-10.0, 0.0, 10.0]) {
            final r = readSevenSegment(photo, [
              for (final (i, l) in _labels.indexed)
                OcrElement(
                  text: l.text,
                  box: l.box.shift(Offset(dx + tilt * (i - 1), dy)),
                ),
            ])!;
            runs++;
            expect(r.systolic, anyOf(isNull, sys));
            expect(r.diastolic, anyOf(isNull, dia));
            expect(r.pulse, anyOf(isNull, pulse));
            if (r.confidence == OcrConfidence.high) complete++;
          }
        }
      }
    }
    expect(complete, greaterThan(runs * 0.9));
  });

  test('blank display gives no values', () {
    final r = readSevenSegment(_draw('', '', ''), _labels)!;
    expect(r, const OcrResult.empty());
  });

  test('returns null without labels', () {
    expect(readSevenSegment(_draw('136', '94', '73'), const []), isNull);
  });
}
