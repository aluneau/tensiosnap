// Draws each screen for tool/screenshots.sh. The readings are invented, except
// the scanned one: the script provides a real photo, read by the real reader.
// The size is fixed (App Store 6.9", without the status bar), whatever the
// simulator's screen.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart'
    show databaseFactory, inMemoryDatabasePath;
import 'package:tension/data/reading_repository.dart';
import 'package:tension/l10n/app_localizations.dart';
import 'package:tension/main.dart';
import 'package:tension/models/reading.dart';
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/scan/frame_reader.dart';
import 'package:tension/scan/live_scanner.dart';
import 'package:tension/state/providers.dart';
import 'package:tension/ui/confirm_screen.dart';
import 'package:tension/ui/results_screen.dart';
import 'package:tension/ui/scan_screen.dart';

import '../test/bgra_frame.dart';

const _screen = Size(440, 956);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final docs = await getApplicationDocumentsDirectory();
  final done = File('${docs.path}/shots-done');
  if (done.existsSync()) done.deleteSync();
  final photo = await File('${docs.path}/monitor.jpeg').readAsBytes();

  for (final language in ['en', 'fr']) {
    final repo = await ReadingRepository.create(
      databaseFactory,
      inMemoryDatabasePath,
    );
    for (final r in await repo.getAll()) {
      await repo.delete(r.id!);
    }
    const sys = [128, 124, 131, 122, 126, 119, 125, 121, 127, 118, 123, 120];
    const dia = [82, 79, 84, 78, 81, 76, 80, 77, 82, 75, 79, 78];
    const pulse = [71, 68, 74, 66, 70, 65, 69, 72, 67, 64, 68, 66];
    final now = DateTime.now();
    for (var i = 0; i < sys.length; i++) {
      await repo.insert(
        Reading(
          takenAt: now.subtract(Duration(hours: 5 + 37 * (11 - i))),
          systolic: sys[i],
          diastolic: dia[i],
          pulse: pulse[i],
          arm: i.isEven ? Arm.left : Arm.right,
          note: i == 10
              ? (language == 'fr' ? 'après le café' : 'after coffee')
              : null,
        ),
      );
    }
    for (final (name, screen) in <(String, Widget?)>[
      ('home', null),
      ('scan', const ScanScreen()),
      (
        'confirm',
        ConfirmScreen(
          ocrResult: OcrResult.of(110, 74, 78),
          initialArm: Arm.left,
        ),
      ),
      ('results', const ResultsScreen()),
    ]) {
      final boundary = GlobalKey();
      runApp(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            readingRepositoryProvider.overrideWith((ref) async => repo),
            liveScannerFactoryProvider.overrideWithValue(
              () => _PhotoScanner(photo),
            ),
          ],
          child: FittedBox(
            child: RepaintBoundary(
              key: boundary,
              child: SizedBox.fromSize(
                size: _screen,
                child: MediaQuery(
                  data: const MediaQueryData(
                    size: _screen,
                    devicePixelRatio: 3,
                    padding: EdgeInsets.only(top: 24, bottom: 24),
                    viewPadding: EdgeInsets.only(top: 24, bottom: 24),
                  ),
                  child: screen == null
                      ? TensionApp(locale: Locale(language))
                      : _Single(Locale(language), screen),
                ),
              ),
            ),
          ),
        ),
      );
      if (name == 'scan') {
        // The screen closes shortly after showing 3/3.
        while (!_shows(boundary.currentContext, '3/3')) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 2500));
      }
      final image =
          await (boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('${docs.path}/shot-$language-$name.png')
          .writeAsBytes(png!.buffer.asUint8List(), flush: true);
    }
  }
  await done.writeAsString('done');
}

bool _shows(BuildContext? context, String text) {
  var found = false;
  void visit(Element e) {
    final w = e.widget;
    if (w is Text && (w.data ?? '').contains(text)) found = true;
    if (!found) e.visitChildren(visit);
  }

  context?.visitChildElements(visit);
  return found;
}

class _Single extends StatelessWidget {
  const _Single(this.locale, this.screen);
  final Locale locale;
  final Widget screen;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.red)),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: screen,
  );
}

/// Plays one photo as the camera stream, read by the app's real reader.
class _PhotoScanner implements LiveScanner {
  _PhotoScanner(this.jpeg);

  final Uint8List jpeg;
  final _reader = FrameReader();
  final _frames = StreamController<ScanFrame>();
  late final RawFrame _frame = bgraFrame(img.decodeImage(jpeg)!);
  bool _disposed = false;

  @override
  Future<void> start() async => unawaited(_run());

  Future<void> _run() async {
    final clock = Stopwatch()..start();
    while (!_disposed) {
      final at = clock.elapsed;
      final display = (await _reader.read(_frame)).display;
      if (!_disposed) _frames.add(ScanFrame(at, previewSize, display));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    await _reader.dispose();
    await _frames.close();
  }

  @override
  Stream<ScanFrame> get frames => _frames.stream;
  @override
  Size get previewSize =>
      Size(_frame.width.toDouble(), _frame.height.toDouble());
  @override
  Widget buildPreview() => Image.memory(jpeg, fit: BoxFit.fill);
  @override
  Future<void> setTorch(bool on) async {}
  @override
  Future<void> dispose() async => _disposed = true;
}
