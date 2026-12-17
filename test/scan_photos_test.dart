// Simulated live scans made from the real photos (personal, not in git).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tension/ocr/luma_image.dart';
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/ocr/seven_segment.dart';
import 'package:tension/scan/scan_tracker.dart';

import 'mlkit_samples.dart';
import 'seven_segment_photos_test.dart' show expected;

void main() {
  for (final MapEntry(key: name, value: want) in expected.entries) {
    final file = File('pictures/$name');
    test(
      'live scans of $name',
      () {
        final photo = img.copyResize(
          img.decodeImage(file.readAsBytesSync())!,
          width: 720,
          interpolation: img.Interpolation.average,
        );
        const k = 720 / 1153;
        final random = math.Random(7);
        double jitter(double size) => (random.nextDouble() - 0.5) * size;
        final frames = <int>[];
        for (var scan = 0; scan < 6; scan++) {
          final tracker = ScanTracker();
          var state = tracker.add(Duration.zero, null);
          final light = 0.5 + random.nextDouble() * 0.7;
          var n = 0;
          while (!state.complete && n < 40) {
            n++;
            // A handheld phone: many frames blurred or noisy, labels missed.
            var p = img.Image.from(photo);
            final blur = random.nextInt(6);
            if (blur > 0) p = img.gaussianBlur(p, radius: blur);
            p = img.adjustColor(p, brightness: light + jitter(0.2));
            p = img.noise(p, random.nextDouble() * 15, random: random);
            final elements = [
              for (final e in mlkitSamples[name]!)
                if (random.nextDouble() > 0.15)
                  OcrElement(
                    text: e.text,
                    box: Rect.fromLTRB(
                      e.box.left * k,
                      e.box.top * k,
                      e.box.right * k,
                      e.box.bottom * k,
                    ).shift(Offset(jitter(18), jitter(18))),
                  ),
            ];
            state = tracker.add(
              Duration(milliseconds: 300 * n),
              readDisplay(PackageImageLuma(p), elements),
            );
            for (final (i, v) in [want.$1, want.$2, want.$3].indexed) {
              expect(state.fields[i].locked, anyOf(isNull, v));
            }
          }
          expect(state.complete, isTrue);
          frames.add(n);
        }
        // ignore: avoid_print
        print('$name: 3/3 after $frames frames');
      },
      skip: !file.existsSync(),
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
