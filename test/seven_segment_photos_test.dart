// Runs the digit decoder on the real photos. They are personal and not in git,
// so the test is skipped when pictures/ is missing.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/ocr/seven_segment.dart';

import 'mlkit_samples.dart';

const expected = {
  '48cded7d-01b1-4c49-b7ac-b42d3f0228db.jpeg': (110, 74, 78),
  'c3071729-21d4-4ec3-8055-8e92d3685fb0.jpeg': (123, 89, 66),
  'd9f4d986-b2d9-42fb-93d2-5c0928de3ea6.jpeg': (136, 91, 73),
  'eb369110-18cb-4433-8764-68ea8aa4764d.jpeg': (136, 94, 73),
};

void main() {
  for (final MapEntry(key: name, value: want) in expected.entries) {
    final file = File('pictures/$name');
    final skip = !file.existsSync();

    test('reads $name', () {
      final photo = img.decodeImage(file.readAsBytesSync())!;
      final r = readSevenSegment(photo, mlkitSamples[name]!)!;
      expect((r.systolic, r.diastolic, r.pulse), want);
      expect(r.confidence, OcrConfidence.high);
    }, skip: skip);

    test(
      'degraded $name is never misread',
      () {
        final photo = img.decodeImage(file.readAsBytesSync())!;
        final random = math.Random(2026);
        var correct = 0;
        final wrong = <String>[];
        const runs = 40;
        for (var i = 0; i < runs; i++) {
          var p = img.Image.from(photo);
          final blur = random.nextInt(5);
          if (blur > 0) p = img.gaussianBlur(p, radius: blur);
          p = img.adjustColor(
            p,
            brightness: 0.5 + random.nextDouble() * 0.8,
            contrast: 0.6 + random.nextDouble() * 0.6,
          );
          p = img.noise(p, random.nextDouble() * 12, random: random);
          // Label boxes are never pixel-perfect either.
          double j() => (random.nextDouble() - 0.5) * 24;
          final elements = [
            for (final e in mlkitSamples[name]!)
              OcrElement(text: e.text, box: e.box.shift(Offset(j(), j()))),
          ];
          final r = readSevenSegment(p, elements);
          final got = (r?.systolic, r?.diastolic, r?.pulse);
          if (got == want) correct++;
          bool bad(int? v, int w) => v != null && v != w;
          if (bad(got.$1, want.$1) ||
              bad(got.$2, want.$2) ||
              bad(got.$3, want.$3)) {
            wrong.add('$got blur=$blur');
          }
        }
        // ignore: avoid_print
        print(
          '$name: $correct/$runs fully read, ${wrong.length} misread $wrong',
        );
        expect(wrong, isEmpty);
        expect(correct, greaterThan(runs * 0.8));
      },
      skip: skip,
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
