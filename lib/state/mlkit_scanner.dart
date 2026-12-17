import '../ocr/mlkit_reader.dart';
import '../ocr/ocr_types.dart';
import 'scanner.dart';

/// Production [ReadingScanner] backed by on-device ML Kit text recognition.
class MlKitScanner implements ReadingScanner {
  MlKitScanner([MlKitReader? reader]) : _reader = reader ?? MlKitReader();

  final MlKitReader _reader;

  @override
  Future<OcrResult> scan(String imagePath) => _reader.read(imagePath);

  void dispose() => _reader.dispose();
}

/// Override to install in the root `ProviderScope`.
final mlKitScannerOverride = readingScannerProvider.overrideWith((ref) {
  final scanner = MlKitScanner();
  ref.onDispose(scanner.dispose);
  return scanner;
});
