import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'ocr_types.dart';
import 'reading_parser.dart';

/// Runs on-device ML Kit text recognition on a photo and parses the result.
class MlKitReader {
  MlKitReader()
    : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  /// Recognises text in the image at [imagePath] and extracts the reading.
  /// Never throws: any failure yields [OcrResult.empty].
  Future<OcrResult> read(String imagePath) async {
    try {
      final recognized = await _recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      final elements = flatten(recognized);
      final result = parseReading(elements);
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
