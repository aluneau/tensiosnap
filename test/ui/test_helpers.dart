import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/data/reading_repository.dart';
import 'package:tension/l10n/app_localizations.dart';
import 'package:tension/models/reading.dart';
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/ocr/seven_segment.dart';
import 'package:tension/scan/live_scanner.dart';
import 'package:tension/state/providers.dart';
import 'package:tension/state/scanner.dart';

/// In-memory repository; the no-isolate factory works inside fake-async
/// widget tests.
Future<ReadingRepository> openTestRepo() =>
    ReadingRepository.create(databaseFactoryFfiNoIsolate, inMemoryDatabasePath);

class FakeScanner implements ReadingScanner {
  FakeScanner(this.result);

  final OcrResult result;
  final scannedPaths = <String>[];

  @override
  Future<OcrResult> scan(String imagePath) async {
    scannedPaths.add(imagePath);
    return result;
  }
}

/// A camera whose frames are sent by the test.
class FakeLiveScanner implements LiveScanner {
  FakeLiveScanner({this.denied = false});

  final bool denied;
  final _frames = StreamController<ScanFrame>.broadcast(sync: true);
  bool disposed = false;
  var _now = Duration.zero;

  /// Sends one frame; null values are unreadable rows.
  void send(int? sys, int? dia, int? pulse) {
    _now += const Duration(milliseconds: 300);
    final x = _now.inMilliseconds % 600 == 0 ? 120.0 : 100.0;
    final frame = DisplayFrame(Offset(x, 300), const Offset(0, 120));
    RowEvidence row(int i, int? v) => RowEvidence(
      value: v,
      best: v,
      reject: v == null ? RowReject.lowMargin : RowReject.none,
      corners: [
        frame.toImage(1.2, i.toDouble()),
        frame.toImage(2.2, i.toDouble()),
        frame.toImage(2.2, i + 0.8),
        frame.toImage(1.2, i + 0.8),
      ],
    );
    _frames.add(
      ScanFrame(
        _now,
        previewSize,
        DisplayReading(frame, row(0, sys), row(1, dia), row(2, pulse)),
      ),
    );
  }

  @override
  Future<void> start() async {
    if (denied) throw CameraDeniedException();
  }

  @override
  Stream<ScanFrame> get frames => _frames.stream;
  @override
  Size get previewSize => const Size(720, 1280);
  @override
  Widget buildPreview() => const SizedBox.expand();
  @override
  Future<void> setTorch(bool on) async {}
  @override
  Future<void> dispose() async => disposed = true;
}

class FakeImagePicker extends Fake implements ImagePicker {
  FakeImagePicker(this.path);

  /// Null simulates the user cancelling the camera.
  final String? path;
  int calls = 0;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    calls++;
    return path == null ? null : XFile(path!);
  }
}

/// Uses a tall surface so lazy lists build every item.
void useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

List<Override> baseOverrides(
  ReadingRepository repo, {
  ReadingScanner? scanner,
  ImagePicker? picker,
  LiveScanner? camera,
}) => [
  liveScannerFactoryProvider.overrideWithValue(
    () => camera ?? FakeLiveScanner(),
  ),
  readingRepositoryProvider.overrideWith((ref) async => repo),
  readingScannerProvider.overrideWithValue(
    scanner ?? FakeScanner(const OcrResult.empty()),
  ),
  if (picker != null) imagePickerProvider.overrideWithValue(picker),
];

/// Pumps [home] in a localized app. When [pushed] is true, [home] is pushed
/// on top of a launcher page so that it can pop.
Future<void> pumpTestApp(
  WidgetTester tester, {
  required Widget home,
  required ReadingRepository repo,
  Locale locale = const Locale('en'),
  ReadingScanner? scanner,
  ImagePicker? picker,
  LiveScanner? camera,
  bool pushed = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    ProviderScope(
      overrides: baseOverrides(
        repo,
        scanner: scanner,
        picker: picker,
        camera: camera,
      ),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: pushed
            ? Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => home)),
                      child: const Text('launcher'),
                    ),
                  ),
                ),
              )
            : home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (pushed) {
    await tester.tap(find.text('launcher'));
    await tester.pumpAndSettle();
  }
}

Reading reading({
  int? id,
  required DateTime at,
  int sys = 120,
  int dia = 80,
  int pulse = 70,
  Arm arm = Arm.left,
  String? note,
}) => Reading(
  id: id,
  takenAt: at,
  systolic: sys,
  diastolic: dia,
  pulse: pulse,
  arm: arm,
  note: note,
);
