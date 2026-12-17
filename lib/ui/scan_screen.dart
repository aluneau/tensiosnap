import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../ocr/ocr_types.dart';
import '../scan/live_scanner.dart';
import '../scan/scan_log.dart';
import '../scan/scan_tracker.dart';

/// What the user left the scan with. Null means cancelled.
sealed class ScanOutcome {
  const ScanOutcome();
}

/// Values to check on the confirmation screen; possibly none, to type them.
class ScanValues extends ScanOutcome {
  const ScanValues(this.result);
  final OcrResult result;
}

/// The user prefers to take a single photo.
class ScanTakePhoto extends ScanOutcome {
  const ScanTakePhoto();
}

const _lockedColor = Color(0xFF1B7F3B);

/// Live camera view that reads the monitor and counts the confirmed values.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen>
    with WidgetsBindingObserver {
  LiveScanner? _scanner;
  StreamSubscription<ScanFrame>? _subscription;
  Timer? _slow, _stale;
  bool _starting = false, _denied = false, _torch = false;
  bool _isSlow = false, _done = false;
  Object? _error;

  var _tracker = ScanTracker();
  ScanState _state = const ScanState([
    FieldState(),
    FieldState(),
    FieldState(),
  ]);

  /// Latest frame in which the display was found, for the overlay.
  ScanFrame? _visible;
  List<List<Offset>> _corners = const [[], [], []];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setPreferredOrientations([]);
    _stop();
    ScanLog.add({'left': true});
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The permission dialog also makes the app inactive: ignore it.
    if (_starting || _done) return;
    if (state == AppLifecycleState.resumed) {
      if (_scanner == null) _start();
    } else if (_scanner != null) {
      setState(_stop);
    }
  }

  Future<void> _start() async {
    final scanner = ref.read(liveScannerFactoryProvider)();
    _starting = true;
    _denied = _isSlow = false;
    _error = null;
    _tracker = ScanTracker();
    _state = const ScanState([FieldState(), FieldState(), FieldState()]);
    try {
      await scanner.start();
    } on CameraDeniedException {
      _denied = true;
    } catch (e) {
      _error = e;
    }
    _starting = false;
    if (!mounted || _denied || _error != null) {
      unawaited(scanner.dispose());
      if (mounted) setState(() {});
      return;
    }
    _subscription = scanner.frames.listen(_onFrame);
    _slow = Timer(
      const Duration(seconds: 12),
      () => setState(() => _isSlow = true),
    );
    setState(() => _scanner = scanner);
  }

  void _stop() {
    _slow?.cancel();
    _stale?.cancel();
    _subscription?.cancel();
    final scanner = _scanner;
    _scanner = null;
    _visible = null;
    _torch = false;
    if (scanner != null) unawaited(scanner.dispose());
  }

  void _onFrame(ScanFrame frame) {
    if (_done || !mounted) return;
    final before = _state.lockedCount;
    final state = _tracker.add(frame.at, frame.display);
    if (state.lockedCount > before) HapticFeedback.mediumImpact();
    ScanLog.add({
      'ms': frame.at.inMilliseconds,
      'locked': [for (final f in state.fields) f.locked],
    });

    setState(() {
      _state = state;
      final display = frame.display;
      if (display == null) {
        _visible = null;
        return;
      }
      _corners = [
        for (final (i, row) in display.rows.indexed)
          _smooth(
            _visible == null ? const [] : _corners[i],
            row.corners,
            display.frame.down.distance * 0.15,
          ),
      ];
      _visible = frame;
    });
    // Do not leave numbers floating where the display no longer is.
    _stale?.cancel();
    _stale = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _visible = null);
    });

    if (state.complete) _finish();
  }

  /// Follows small movements softly and jumps on large ones.
  static List<Offset> _smooth(List<Offset> old, List<Offset> now, double jump) {
    if (old.length != now.length) return now;
    return [
      for (final (i, p) in now.indexed)
        (p - old[i]).distance > jump ? p : Offset.lerp(old[i], p, 0.5)!,
    ];
  }

  Future<void> _finish() async {
    _done = true;
    final result = _state.result;
    unawaited(HapticFeedback.heavyImpact());
    // Let the user see "3/3 OK".
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted) Navigator.of(context).pop(ScanValues(result));
  }

  void _leave(ScanOutcome outcome) {
    if (_done) return;
    _done = true;
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scanner = _scanner;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(l10n.newMeasurement),
        actions: [
          if (scanner != null)
            IconButton(
              tooltip: l10n.scanLight,
              icon: Icon(_torch ? Icons.flash_on : Icons.flash_off),
              onPressed: () {
                setState(() => _torch = !_torch);
                scanner.setTorch(_torch);
              },
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: _preview(l10n, scanner)),
            _panel(l10n),
          ],
        ),
      ),
    );
  }

  Widget _preview(AppLocalizations l10n, LiveScanner? scanner) {
    if (_denied || _error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _denied ? l10n.scanDenied : l10n.scanUnavailable,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
        ),
      );
    }
    if (scanner == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final size = scanner.previewSize;
    final visible = _visible;
    return ClipRect(
      child: SizedBox.expand(
        // The overlay is scaled and cropped together with the preview, so it
        // needs no coordinate conversion of its own.
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                scanner.buildPreview(),
                if (visible != null)
                  ExcludeSemantics(
                    child: CustomPaint(
                      painter: _OverlayPainter(visible.size, _corners, _state),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(AppLocalizations l10n) {
    final count = _state.lockedCount;
    final ready = _state.complete;
    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              ready ? l10n.scanCountOk : l10n.scanCount(count),
              style: TextStyle(
                color: ready ? const Color(0xFF6EE79A) : Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (i, label) in [
                l10n.sysShort,
                l10n.diaShort,
                l10n.pulseShort,
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _FieldChip(label, _state.fields[i])),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            ready
                ? ''
                : _isSlow && count < 3
                ? l10n.scanSlowHint
                : _visible == null
                ? l10n.scanAimHint
                : l10n.scanHoldHint,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
          if (count > 0 && !ready)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton(
                onPressed: () => _leave(ScanValues(_state.result)),
                child: Text(l10n.scanContinue(count)),
              ),
            ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => _leave(const ScanValues(OcrResult.empty())),
                icon: const Icon(Icons.edit),
                label: Text(l10n.scanType),
              ),
              TextButton.icon(
                onPressed: () => _leave(const ScanTakePhoto()),
                icon: const Icon(Icons.photo_camera),
                label: Text(l10n.scanPhoto),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Status of one value; icon and "?" carry the meaning, not only the colour.
class _FieldChip extends StatelessWidget {
  const _FieldChip(this.label, this.field);

  final String label;
  final FieldState field;

  @override
  Widget build(BuildContext context) {
    final locked = field.locked;
    final text = locked != null
        ? '$locked'
        : field.tentative != null
        ? '${field.tentative}?'
        : '…';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: locked != null ? _lockedColor : null,
        border: Border.all(
          color: locked != null ? _lockedColor : Colors.white54,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          FittedBox(
            child: Row(
              children: [
                if (locked != null)
                  const Icon(Icons.check, color: Colors.white, size: 22),
                Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Outlines the digits on the monitor and writes what was read beside them, so
/// both can be compared at a glance.
class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.frameSize, this.corners, this.state);

  final Size frameSize;
  final List<List<Offset>> corners;
  final ScanState state;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / frameSize.width, size.height / frameSize.height);
    for (final (i, quad) in corners.indexed) {
      final field = state.fields[i];
      final value = field.locked ?? field.tentative;
      if (quad.length != 4 || value == null) continue;
      final locked = field.locked != null;
      final height = (quad[3] - quad[0]).distance;

      // A little room around the digits.
      final center = quad.reduce((a, b) => a + b) / 4;
      final box = [
        for (final p in quad)
          p + (p - center) / (p - center).distance * height * 0.15,
      ];
      final outline = Path()..addPolygon(box, true);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = height * 0.05
        ..color = locked ? _lockedColor : const Color(0xFFFFB300);
      if (locked) {
        canvas
          ..drawPath(outline, Paint()..color = const Color(0x401B7F3B))
          ..drawPath(outline, stroke);
      } else {
        _dashed(canvas, outline, stroke, height * 0.12);
      }

      final text = TextPainter(
        text: TextSpan(
          text: locked ? '✓ $value' : '$value?',
          style: TextStyle(
            color: locked ? Colors.white : Colors.black,
            fontSize: height * 0.42,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pad = height * 0.1;
      final middle = (box[1] + box[2]) / 2;
      final tag = Rect.fromLTWH(
        math.min(middle.dx + pad, frameSize.width - text.width - 3 * pad),
        middle.dy - text.height / 2 - pad / 2,
        text.width + 2 * pad,
        text.height + pad,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(tag, Radius.circular(pad * 1.5)),
        Paint()..color = locked ? _lockedColor : const Color(0xFFFFB300),
      );
      text.paint(canvas, tag.topLeft + Offset(pad, pad / 2));
    }
  }

  static void _dashed(Canvas canvas, Path path, Paint paint, double dash) {
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash * 2) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => true;
}
