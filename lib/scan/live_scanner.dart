import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ocr/seven_segment.dart';

/// One analysed camera frame.
class ScanFrame {
  const ScanFrame(this.at, this.size, this.display);

  final Duration at;

  /// Size of the upright frame; [display] uses its coordinates.
  final Size size;

  /// Null if the display was not found.
  final DisplayReading? display;
}

class CameraDeniedException implements Exception {}

/// The camera, plus the reading of its frames.
abstract interface class LiveScanner {
  /// Throws [CameraDeniedException] if the user refused the camera.
  Future<void> start();

  Stream<ScanFrame> get frames;

  /// Upright size of the preview, once started.
  Size get previewSize;
  Widget buildPreview();

  Future<void> setTorch(bool on);
  Future<void> dispose();
}

/// Creates the scanner. Overridden in `main.dart`, and by fakes in tests.
final liveScannerFactoryProvider = Provider<LiveScanner Function()>(
  (ref) => throw UnimplementedError('must be overridden (see main.dart)'),
);
