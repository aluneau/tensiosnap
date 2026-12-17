// Draws each screen with invented data for tool/screenshots.sh. The monitor is
// a drawing, so no personal photo or reading appears in the pictures.
// The size is fixed (App Store 6.9", without the status bar), whatever the
// simulator's screen.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:tension/ocr/seven_segment.dart';
import 'package:tension/scan/live_scanner.dart';
import 'package:tension/state/providers.dart';
import 'package:tension/ui/confirm_screen.dart';
import 'package:tension/ui/results_screen.dart';
import 'package:tension/ui/scan_screen.dart';

const _screen = Size(440, 956);
const _unit = 190.0;
const _frame = DisplayFrame(Offset(130, 440), Offset(0, _unit));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final docs = await getApplicationDocumentsDirectory();
  final done = File('${docs.path}/shots-done');
  if (done.existsSync()) done.deleteSync();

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
          ocrResult: OcrResult.of(122, 79, 68),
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
            liveScannerFactoryProvider.overrideWithValue(_DrawnMonitor.new),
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
      await Future<void>.delayed(const Duration(milliseconds: 2500));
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

class _DrawnMonitor implements LiveScanner {
  final _frames = StreamController<ScanFrame>();

  @override
  Future<void> start() async {
    var n = 0;
    Timer.periodic(const Duration(milliseconds: 300), (t) {
      if (_frames.isClosed) return t.cancel();
      n++;
      // SYS and DIA get confirmed; PULSE stays "being checked".
      _frames.add(
        ScanFrame(
          Duration(milliseconds: 300 * n),
          previewSize,
          DisplayReading(
            DisplayFrame(
              _frame.origin + Offset(n.isEven ? 12 : 0, 0),
              _frame.down,
            ),
            _row(122, 0.31, 0.83, 1.685),
            _row(79, 1.32, 0.83, 1.07),
            n < 3 ? _row(68, 2.21, 0.61, 0.775) : _unclear,
          ),
        ),
      );
    });
  }

  static final _unclear = RowEvidence(
    best: 68,
    reject: RowReject.lowMargin,
    corners: _row(68, 2.21, 0.61, 0.775).corners,
  );

  static RowEvidence _row(int value, double y, double h, double w) =>
      RowEvidence(
        value: value,
        best: value,
        corners: [
          _frame.toImage(2.25 - w, y - h / 2),
          _frame.toImage(2.25, y - h / 2),
          _frame.toImage(2.25, y + h / 2),
          _frame.toImage(2.25 - w, y + h / 2),
        ],
      );

  @override
  Stream<ScanFrame> get frames => _frames.stream;
  @override
  Size get previewSize => const Size(720, 1280);
  @override
  Widget buildPreview() => CustomPaint(painter: _MonitorPainter());
  @override
  Future<void> setTorch(bool on) async {}
  @override
  Future<void> dispose() async => unawaited(_frames.close());
}

class _MonitorPainter extends CustomPainter {
  static const _lit = {
    '2': 'abged', '6': 'afgedc', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg', //
    '1': 'bc',
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF8D7B68),
    );
    RRect box(double l, double t, double r, double b, double radius) =>
        RRect.fromLTRBR(l, t, r, b, Radius.circular(radius));
    canvas
      ..drawRRect(
        box(40, 270, 690, 1130, 60),
        Paint()..color = const Color(0xFFE9EDF1),
      )
      ..drawRRect(
        box(90, 340, 640, 990, 24),
        Paint()..color = const Color(0xFFB9C0B4),
      )
      ..drawRRect(
        box(250, 1030, 480, 1095, 32),
        Paint()..color = const Color(0xFF4A6572),
      );
    for (final (i, label) in ['SYS', 'DIA', 'PULSE'].indexed) {
      final p = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Color(0xFF30352F),
            fontSize: 32,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(
        canvas,
        _frame.toImage(0, i.toDouble()) - Offset(0, p.height / 2),
      );
    }
    _digits(canvas, '122', 0.31, 0.83, 0.455, 0.615);
    _digits(canvas, '79', 1.32, 0.83, 0.455, 0.615);
    _digits(canvas, '68', 2.21, 0.61, 0.33, 0.445);
  }

  static void _digits(
    Canvas c,
    String text,
    double cy,
    double h,
    double w,
    double pitch,
  ) {
    final paint = Paint()..color = const Color(0xFF232823);
    for (var i = 0; i < text.length; i++) {
      final right = 2.25 - (text.length - 1 - i) * pitch;
      final o = _frame.toImage(right - w, cy - h / 2);
      final ww = w * _unit, hh = h * _unit, s = ww * 0.2, g = 2.0;
      void bar(double l, double t, double r, double b) => c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(o.dx + l, o.dy + t, o.dx + r, o.dy + b),
          const Radius.circular(4),
        ),
        paint,
      );
      for (final seg in _lit[text[i]]!.split('')) {
        switch (seg) {
          case 'a':
            bar(s + g, 0, ww - s - g, s);
          case 'b':
            bar(ww - s, g, ww, hh / 2 - g);
          case 'c':
            bar(ww - s, hh / 2 + g, ww, hh - g);
          case 'd':
            bar(s + g, hh - s, ww - s - g, hh);
          case 'e':
            bar(0, hh / 2 + g, s, hh - g);
          case 'f':
            bar(0, g, s, hh / 2 - g);
          case 'g':
            bar(s + g, hh / 2 - s / 2, ww - s - g, hh / 2 + s / 2);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_MonitorPainter old) => false;
}
