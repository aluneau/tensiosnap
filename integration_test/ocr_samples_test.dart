// On-device OCR check: runs the real ML Kit reader on the sample photos.
//
//   ./tool/gen_sample_photos.sh
//   flutter test integration_test/ocr_samples_test.dart -d <iphone>
//
// Expected values are keyed by file name; photos without an entry are only
// logged (useful to collect raw OCR output for new parser fixtures).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tension/ocr/mlkit_reader.dart';
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/scan/frame_reader.dart';

import '../test/bgra_frame.dart';
import 'sample_photos.g.dart';

const expected = <String, (int, int, int)>{
  '48cded7d-01b1-4c49-b7ac-b42d3f0228db.jpeg': (110, 74, 78),
  'c3071729-21d4-4ec3-8055-8e92d3685fb0.jpeg': (123, 89, 66),
  'd9f4d986-b2d9-42fb-93d2-5c0928de3ea6.jpeg': (136, 91, 73),
  'eb369110-18cb-4433-8764-68ea8aa4764d.jpeg': (136, 94, 73),
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MlKitReader reader;
  late Directory dir;

  setUpAll(() async {
    reader = MlKitReader();
    dir = await getTemporaryDirectory();
  });
  tearDownAll(() => reader.dispose());

  // A phone camera stores the sensor's pixels sideways plus an EXIF tag saying
  // how to turn them. The samples have no tag, so add one.
  for (final MapEntry(key: tag, value: angle) in {
    6: 270,
    3: 180,
    8: 90,
  }.entries) {
    for (final entry in samplePhotosBase64.entries) {
      testWidgets('EXIF $tag ${entry.key}', (tester) async {
        final upright = img.decodeImage(base64Decode(entry.value))!;
        final raw = img.copyRotate(upright, angle: angle);
        raw.exif.imageIfd.orientation = tag;
        final file = File('${dir.path}/exif$tag-${entry.key}');
        await file.writeAsBytes(img.encodeJpg(raw, quality: 95));

        final result = (await tester.runAsync(() => reader.read(file.path)))!;
        // ignore: avoid_print
        print('OCR_EXIF $tag ${entry.key} -> $result');
        final want = expected[entry.key];
        if (want == null) return;
        expect((result.systolic, result.diastolic, result.pulse), want);
      });
    }
  }

  // The same photos as raw 720p camera frames, with padded rows like iOS.
  for (final entry in samplePhotosBase64.entries) {
    testWidgets('FRAME ${entry.key}', (tester) async {
      final frame = bgraFrame(img.decodeImage(base64Decode(entry.value))!);
      final frames = FrameReader();
      final (:elements, :display) = (await tester.runAsync(
        () => frames.read(frame),
      ))!;
      await frames.dispose();
      final got = (
        display?.sys.value,
        display?.dia.value,
        display?.pulse.value,
      );
      // ignore: avoid_print
      print('OCR_FRAME ${entry.key} -> $got (${elements.length} texts)');
      final want = expected[entry.key];
      if (want != null) expect(got, want);
    });
  }

  for (final entry in samplePhotosBase64.entries) {
    testWidgets('OCR ${entry.key}', (tester) async {
      final file = File('${dir.path}/${entry.key}');
      await file.writeAsBytes(base64Decode(entry.value));

      // runAsync: ML Kit is a real platform call, not fake-async friendly.
      final result = (await tester.runAsync(() => reader.read(file.path)))!;
      // ignore: avoid_print
      print('OCR_SAMPLE ${entry.key} -> $result');

      final want = expected[entry.key];
      if (want == null) return;
      expect(
        (result.systolic, result.diastolic, result.pulse),
        want,
        reason: 'confidence: ${result.confidence.name}',
      );
      expect(result.confidence, isNot(OcrConfidence.none));
    });
  }
}
