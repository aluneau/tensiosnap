import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tension/scan/frame_reader.dart';

/// [photo] as an iOS camera frame: 720 pixels wide BGRA with padded rows.
RawFrame bgraFrame(img.Image photo, {int padding = 64}) {
  final p = img.copyResize(
    photo,
    width: 720,
    interpolation: img.Interpolation.average,
  );
  final stride = p.width * 4 + padding;
  final bytes = Uint8List(stride * p.height);
  for (final px in p) {
    final i = px.y * stride + px.x * 4;
    bytes[i] = px.b.toInt();
    bytes[i + 1] = px.g.toInt();
    bytes[i + 2] = px.r.toInt();
    bytes[i + 3] = 255;
  }
  return RawFrame(
    bytes: bytes,
    width: p.width,
    height: p.height,
    stride: stride,
    bgra: true,
  );
}
