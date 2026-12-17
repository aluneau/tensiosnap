import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../ocr/luma_image.dart';
import '../ocr/mlkit_reader.dart';
import '../ocr/ocr_types.dart';
import '../ocr/seven_segment.dart';

/// A raw camera frame: BGRA on iOS (already upright), NV21 on Android.
class RawFrame {
  const RawFrame({
    required this.bytes,
    required this.width,
    required this.height,
    required this.stride,
    required this.bgra,
    this.rotation = 0,
  });

  final Uint8List bytes;
  final int width, height, stride, rotation;
  final bool bgra;

  LumaImage get luma => bgra
      ? Bgra8888Luma(bytes, width, height, stride)
      : Nv21Luma(bytes, width, height, rotation);
}

/// Reads the monitor in raw camera frames.
class FrameReader {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<({List<OcrElement> elements, DisplayReading? display})> read(
    RawFrame frame,
  ) async {
    final recognized = await _recognizer.processImage(
      InputImage.fromBytes(
        bytes: frame.bytes,
        metadata: InputImageMetadata(
          size: Size(frame.width.toDouble(), frame.height.toDouble()),
          rotation:
              InputImageRotationValue.fromRawValue(frame.rotation) ??
              InputImageRotation.rotation0deg,
          format: frame.bgra
              ? InputImageFormat.bgra8888
              : InputImageFormat.nv21,
          bytesPerRow: frame.stride,
        ),
      ),
    );
    final elements = MlKitReader.flatten(recognized);
    // Cheap check first: most frames without the monitor stop here.
    if (locateDisplay(elements) == null) {
      return (elements: elements, display: null);
    }
    final display = await compute(_decode, (frame, elements));
    return (elements: elements, display: display);
  }

  Future<void> dispose() => _recognizer.close();
}

DisplayReading? _decode((RawFrame, List<OcrElement>) input) =>
    readDisplay(input.$1.luma, input.$2);
