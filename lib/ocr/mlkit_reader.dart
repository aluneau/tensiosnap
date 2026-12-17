import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, debugPrint, kDebugMode;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'package:image/image.dart' as img;

import 'ocr_types.dart';
import 'seven_segment.dart';

/// Reads a photo of the monitor, entirely on the device.
///
/// ML Kit finds the printed labels, then [readSevenSegment] decodes the LCD
/// digits next to them. ML Kit's own numbers are never used: it misreads LCD
/// digits, and guessing which value is which from what it did see can put DIA
/// in SYS. Without labels the result is empty.
class MlKitReader {
  MlKitReader()
    : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  /// Recognises text in the image at [imagePath] and extracts the reading.
  /// Never throws: any failure yields [OcrResult.empty].
  Future<OcrResult> read(String imagePath) async {
    try {
      final bytes = await File(imagePath).readAsBytes();
      final photo = await compute(_decodeUpright, bytes);
      if (photo == null) return const OcrResult.empty();
      // ML Kit must get the same upright pixels as the digit decoder. Given the
      // file, it reports positions in the sensor's sideways pixels on iOS.
      final recognized = await _recognizer.processImage(
        InputImage.fromBitmap(
          bitmap: photo.getBytes(order: img.ChannelOrder.rgba),
          width: photo.width,
          height: photo.height,
        ),
      );
      final elements = flatten(recognized);
      final result =
          await compute(_readDigits, (photo, elements)) ??
          const OcrResult.empty();
      if (kDebugMode) {
        // Raw OCR dump: copy these lines into a parser test fixture when a
        // real photo is misread.
        for (final e in elements) {
          debugPrint('OCR element: $e');
        }
        debugPrint('OCR result: $result');
      }
      return result;
    } catch (e) {
      debugPrint('MlKitReader: OCR failed: $e');
      return const OcrResult.empty();
    }
  }

  /// Flattens ML Kit's block → line → element tree into [OcrElement]s.
  ///
  /// Element level is used because each element carries its own tight box
  /// (labels and numbers on the same row end up in one line, e.g.
  /// "SYS 110"). The parser re-merges digits that ML Kit split into several
  /// elements. A line without elements (or a block without lines) is used
  /// as a whole so no text is lost; the parser splits its words itself.
  static List<OcrElement> flatten(RecognizedText recognized) {
    final out = <OcrElement>[];
    for (final block in recognized.blocks) {
      if (block.lines.isEmpty) {
        out.add(OcrElement(text: block.text, box: block.boundingBox));
        continue;
      }
      for (final line in block.lines) {
        if (line.elements.isEmpty) {
          out.add(OcrElement(text: line.text, box: line.boundingBox));
          continue;
        }
        for (final element in line.elements) {
          out.add(OcrElement(text: element.text, box: element.boundingBox));
        }
      }
    }
    return out;
  }

  /// Releases the native recognizer.
  void dispose() {
    _recognizer.close();
  }
}

/// Decodes the file and applies its EXIF orientation: phones store the sensor's
/// pixels sideways plus a tag saying how to turn them.
img.Image? _decodeUpright(Uint8List bytes) {
  final photo = img.decodeImage(bytes);
  if (photo == null) return null;
  return img
      .bakeOrientation(photo)
      .convert(format: img.Format.uint8, numChannels: 4, alpha: 255);
}

OcrResult? _readDigits((img.Image, List<OcrElement>) input) =>
    readSevenSegment(input.$1, input.$2);
