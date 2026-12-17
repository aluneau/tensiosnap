import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Brightness (0–255) of an upright picture, whatever its pixel format.
abstract interface class LumaImage {
  int get width;
  int get height;

  /// [x] and [y] must be inside the picture.
  double lumaAt(int x, int y);
}

class PackageImageLuma implements LumaImage {
  const PackageImageLuma(this.image);

  final img.Image image;

  @override
  int get width => image.width;
  @override
  int get height => image.height;
  @override
  double lumaAt(int x, int y) => image.getPixel(x, y).luminance.toDouble();
}

/// iOS camera frame. Rows may be padded: [stride] is the bytes per row.
class Bgra8888Luma implements LumaImage {
  const Bgra8888Luma(this.bytes, this.width, this.height, this.stride);

  final Uint8List bytes;
  final int stride;
  @override
  final int width;
  @override
  final int height;

  @override
  double lumaAt(int x, int y) {
    final i = y * stride + x * 4;
    return 0.114 * bytes[i] + 0.587 * bytes[i + 1] + 0.299 * bytes[i + 2];
  }
}

/// Android camera frame: the Y plane comes first. The sensor's picture must be
/// turned clockwise by [rotation] degrees to be upright.
class Nv21Luma implements LumaImage {
  const Nv21Luma(this.bytes, this.rawWidth, this.rawHeight, this.rotation);

  final Uint8List bytes;
  final int rawWidth, rawHeight, rotation;

  bool get _sideways => rotation == 90 || rotation == 270;

  @override
  int get width => _sideways ? rawHeight : rawWidth;
  @override
  int get height => _sideways ? rawWidth : rawHeight;

  @override
  double lumaAt(int x, int y) {
    final (px, py) = switch (rotation) {
      90 => (y, rawHeight - 1 - x),
      180 => (rawWidth - 1 - x, rawHeight - 1 - y),
      270 => (rawWidth - 1 - y, x),
      _ => (x, y),
    };
    return bytes[py * rawWidth + px].toDouble();
  }
}
