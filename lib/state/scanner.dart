import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ocr/ocr_types.dart';

/// Reads blood-pressure values from a photo of the monitor.
abstract class ReadingScanner {
  Future<OcrResult> scan(String imagePath);
}

/// The scanner used by the app. There is no default: `main.dart` overrides it
/// with the ML Kit implementation (see `mlkit_scanner.dart`), and tests
/// override it with fakes. Keeping the ML Kit import out of this file lets
/// widget tests compile without the native plugin.
final readingScannerProvider = Provider<ReadingScanner>(
  (ref) => throw UnimplementedError(
    'readingScannerProvider must be overridden (see main.dart)',
  ),
);
