import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tension/ocr/luma_image.dart';

import 'bgra_frame.dart';

void main() {
  final upright = img.Image(width: 6, height: 4);
  for (final p in upright) {
    final v = p.x * 10 + p.y * 40;
    p.setRgb(v, v, v);
  }

  for (final rotation in [0, 90, 180, 270]) {
    test('NV21 turned by $rotation degrees is read upright', () {
      final raw = img.copyRotate(upright, angle: -rotation);
      final bytes = Uint8List(raw.width * raw.height * 3 ~/ 2);
      for (final p in raw) {
        bytes[p.y * raw.width + p.x] = p.r.toInt();
      }
      final luma = Nv21Luma(bytes, raw.width, raw.height, rotation);
      expect((luma.width, luma.height), (6, 4));
      for (final p in upright) {
        expect(luma.lumaAt(p.x, p.y), p.r, reason: '${p.x},${p.y}');
      }
    });
  }

  test('BGRA rows may be padded', () {
    final photo = img.Image(width: 720, height: 8);
    for (final p in photo) {
      p.setRgb(p.x % 256, p.y * 20, 7);
    }
    final luma = bgraFrame(photo).luma;
    final want = PackageImageLuma(photo);
    for (final p in photo) {
      expect(luma.lumaAt(p.x, p.y), closeTo(want.lumaAt(p.x, p.y), 0.6));
    }
  });
}
