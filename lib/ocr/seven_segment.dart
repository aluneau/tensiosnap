import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:image/image.dart' as img;

import 'luma_image.dart';
import 'ocr_types.dart';

/// Reads the LCD digits of an Omron upper-arm monitor.
///
/// General OCR finds the printed SYS / DIA / PULSE labels reliably but not the
/// seven-segment digits. The labels give the position, scale and tilt of the
/// display; from there we know where each digit is and only have to measure
/// which segments are dark. The layout constants are specific to this display.

/// Position of the display in the photo, derived from the printed labels.
class DisplayFrame {
  const DisplayFrame(this.origin, this.down);

  /// Left edge of the SYS label, at its vertical centre.
  final Offset origin;

  /// Vector from one label row to the next; its length is the layout unit.
  final Offset down;

  Offset get right => Offset(down.dy, -down.dx);

  Offset toImage(double x, double y) => origin + right * x + down * y;
}

/// Finds the label column. Two of the three labels are enough.
DisplayFrame? locateDisplay(List<OcrElement> elements) {
  List<Rect?> boxes(List<String> names) => [
    for (final e in elements)
      if (names.contains(
        e.text.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), ''),
      ))
        e.box,
    null,
  ];
  final sysBoxes = boxes(const ['SYS', '5YS', 'SY5', '5Y5']);
  final diaBoxes = boxes(const ['DIA', 'D1A', 'DLA', 'OIA']);
  final pulseBoxes = boxes(const ['PULSE', 'PUL5E', 'PULSEMIN', 'PUISE']);

  DisplayFrame? best;
  var bestScore = double.negativeInfinity;
  for (final s in sysBoxes) {
    for (final d in diaBoxes) {
      for (final p in pulseBoxes) {
        final rows = [(0, s), (1, d), (2, p)].where((r) => r.$2 != null);
        if (rows.length < 2) continue;
        // Least-squares line through the left edges of the labels.
        final points = [
          for (final r in rows)
            (r.$1.toDouble(), Offset(r.$2!.left, r.$2!.center.dy)),
        ];
        final n = points.length;
        final meanRow = points.fold(0.0, (a, q) => a + q.$1) / n;
        final mean =
            points.fold(Offset.zero, (a, q) => a + q.$2) / n.toDouble();
        var cov = Offset.zero;
        var variance = 0.0;
        for (final q in points) {
          cov += (q.$2 - mean) * (q.$1 - meanRow);
          variance += (q.$1 - meanRow) * (q.$1 - meanRow);
        }
        final down = cov / variance;
        final origin = mean - down * meanRow;
        final unit = down.distance;
        if (down.dy <= 0 || down.dx.abs() > down.dy * 0.5) continue;
        var error = 0.0;
        for (final q in points) {
          error = math.max(
            error,
            (origin + down * q.$1 - q.$2).distance / unit,
          );
        }
        // The small "SYS / DIA" indicator has rows far too close together.
        final labelHeight = rows.first.$2!.height;
        final ratio = unit / labelHeight;
        if (error > 0.2 || ratio < 2 || ratio > 9) continue;
        final score = n - error * 2;
        if (score > bestScore) {
          bestScore = score;
          best = DisplayFrame(origin, down);
        }
      }
    }
  }
  return best;
}

/// Layout of one row of digits, in units of the label spacing.
class _Row {
  const _Row(this.centerY, this.height, this.width, this.pitch);
  final double centerY, height, width, pitch;
}

const _digitsRight = 2.25;
const _rows = [
  _Row(0.31, 0.83, 0.455, 0.615),
  _Row(1.32, 0.83, 0.455, 0.615),
  _Row(2.21, 0.61, 0.33, 0.445),
];

// Segment bits: a=top, b=top right, c=bottom right, d=bottom, e=bottom left,
// f=top left, g=middle.
const _patterns = <int, int>{
  0x3f: 0,
  0x06: 1,
  0x5b: 2,
  0x4f: 3,
  0x66: 4,
  0x6d: 5,
  0x7d: 6,
  0x27: 7, // this display lights the top-left segment for a 7
  0x07: 7,
  0x7f: 8,
  0x6f: 9,
};

/// Area of each segment as fractions of the digit cell: left, top, right,
/// bottom. Strokes are 22% of the digit width thick.
const _segments = [
  (0.26, 0.00, 0.74, 0.12),
  (0.78, 0.14, 1.00, 0.45),
  (0.78, 0.55, 1.00, 0.86),
  (0.26, 0.88, 0.74, 1.00),
  (0.00, 0.55, 0.22, 0.86),
  (0.00, 0.14, 0.22, 0.45),
  (0.26, 0.44, 0.74, 0.56),
];

/// Pixels per layout unit in the straightened display image.
const _scale = 80;
const _left = 0.5, _top = -0.5, _mapWidth = 170, _mapHeight = 290;

/// Minimum difference between the lightest lit segment and the darkest unlit
/// one (0 = background, 1 = ink). Below this the row is left empty.
const _minMargin = 0.2;

/// How much better the best number must fit than any other number; a whole
/// segment is worth 2.
const _minLead = 0.5;

/// Why a row has no [RowEvidence.value].
enum RowReject { none, blank, noFit, lowMargin, lowLead, outOfRange }

/// What one picture says about one row of digits.
class RowEvidence {
  const RowEvidence({
    this.value,
    this.best,
    this.margin = 0,
    this.lead = 0,
    this.reject = RowReject.none,
    this.corners = const [],
  });

  /// The number, only when it is clear-cut and plausible.
  final int? value;

  /// The best guess, even when it was rejected.
  final int? best;
  final double margin, lead;
  final RowReject reject;

  /// Outline of the digits in picture coordinates, clockwise from top left.
  /// Empty without a [best] guess.
  final List<Offset> corners;

  bool get isBlank => reject == RowReject.blank || reject == RowReject.noFit;
}

/// What one picture says about the whole display.
class DisplayReading {
  const DisplayReading(this.frame, this.sys, this.dia, this.pulse);

  final DisplayFrame frame;
  final RowEvidence sys, dia, pulse;

  List<RowEvidence> get rows => [sys, dia, pulse];
}

/// Decodes the digits of [photo], located by the labels in [elements].
/// Returns null when the labels are not found.
DisplayReading? readDisplay(LumaImage photo, List<OcrElement> elements) {
  final frame = locateDisplay(elements);
  if (frame == null) return null;
  final ink = _inkMap(photo, frame);
  return DisplayReading(
    frame,
    _readRow(ink, _rows[0], frame, kSysMin, kSysMax),
    _readRow(ink, _rows[1], frame, kDiaMin, kDiaMax),
    _readRow(ink, _rows[2], frame, kPulseMin, kPulseMax),
  );
}

/// [readDisplay] for a single photo.
OcrResult? readSevenSegment(img.Image photo, List<OcrElement> elements) {
  final reading = readDisplay(PackageImageLuma(photo), elements);
  if (reading == null) return null;
  var sys = reading.sys.value, dia = reading.dia.value;
  if (sys != null && dia != null && sys <= dia) sys = dia = null;
  return OcrResult.of(sys, dia, reading.pulse.value);
}

/// Straightens the display and returns, per pixel, how much darker it is than
/// its surroundings. Being relative, it ignores shadows and reflections.
Float64List _inkMap(LumaImage photo, DisplayFrame frame) {
  final gray = Float64List(_mapWidth * _mapHeight);
  // Average a small grid per output pixel to avoid aliasing.
  final sub = (frame.down.distance / _scale).ceil().clamp(1, 6);
  for (var y = 0; y < _mapHeight; y++) {
    for (var x = 0; x < _mapWidth; x++) {
      var sum = 0.0;
      for (var j = 0; j < sub; j++) {
        for (var i = 0; i < sub; i++) {
          final p = frame.toImage(
            _left + (x + (i + 0.5) / sub) / _scale,
            _top + (y + (j + 0.5) / sub) / _scale,
          );
          sum += photo.lumaAt(
            p.dx.round().clamp(0, photo.width - 1),
            p.dy.round().clamp(0, photo.height - 1),
          );
        }
      }
      gray[y * _mapWidth + x] = sum / (sub * sub);
    }
  }
  // Morphological closing (max then min) wipes strokes thinner than the
  // window, which leaves the background.
  const radius = 8;
  final background = _filter(_filter(gray, radius, math.max), radius, math.min);
  for (var i = 0; i < gray.length; i++) {
    gray[i] = (background[i] - gray[i]) / math.max(background[i], 1);
  }
  return gray;
}

Float64List _filter(
  Float64List src,
  int radius,
  double Function(double, double) pick,
) {
  final tmp = Float64List(src.length), out = Float64List(src.length);
  for (final horizontal in const [true, false]) {
    final from = horizontal ? src : tmp, to = horizontal ? tmp : out;
    for (var y = 0; y < _mapHeight; y++) {
      for (var x = 0; x < _mapWidth; x++) {
        var v = from[y * _mapWidth + x];
        for (var k = -radius; k <= radius; k++) {
          final xx = horizontal ? (x + k).clamp(0, _mapWidth - 1) : x;
          final yy = horizontal ? y : (y + k).clamp(0, _mapHeight - 1);
          v = pick(v, from[yy * _mapWidth + xx]);
        }
        to[y * _mapWidth + x] = v;
      }
    }
  }
  return out;
}

/// Slides the digit layout around its expected place, keeps the best fit and
/// returns the number there; its value is null if it is not clear-cut.
RowEvidence _readRow(
  Float64List rawInk,
  _Row row,
  DisplayFrame frame,
  int min,
  int max,
) {
  final ink = _threshold(rawInk, row);
  if (ink == null) return const RowEvidence(reject: RowReject.blank);
  final candidates =
      <int, ({double score, double margin, List<double> place})>{};
  for (var zoom = 0.9; zoom <= 1.101; zoom += 0.05) {
    for (var shear = -0.08; shear <= 0.081; shear += 0.04) {
      for (var dy = -0.15; dy <= 0.151; dy += 0.03) {
        for (var dx = -0.18; dx <= 0.181; dx += 0.03) {
          final fit = _fit(ink, row, dx, dy, zoom, shear);
          // Not a number at all if an unlit segment is as dark as a lit one.
          if (fit.margin < 0.1) continue;
          final known = candidates[fit.value];
          if (known == null || fit.score > known.score) {
            candidates[fit.value] = (
              score: fit.score,
              margin: fit.margin,
              place: [dx, dy, zoom, shear],
            );
          }
        }
      }
    }
  }
  if (candidates.isEmpty) return const RowEvidence(reject: RowReject.noFit);
  final ranked = candidates.entries.toList()
    ..sort((a, b) => b.value.score.compareTo(a.value.score));
  final MapEntry(key: number, value: best) = ranked.first;
  final lead = ranked.length > 1
      ? best.score - ranked[1].value.score
      : double.maxFinite;
  final reject = best.margin < _minMargin
      ? RowReject.lowMargin
      : lead < _minLead
      ? RowReject.lowLead
      : number < min || number > max
      ? RowReject.outOfRange
      : RowReject.none;

  final [dx, dy, zoom, shear] = best.place;
  final digits = number >= 100 ? 3 : 2;
  final right = _digitsRight + dx;
  final left = right - (row.width + (digits - 1) * row.pitch) * zoom;
  final h = row.height * zoom, cy = row.centerY + dy, lean = shear * h / 2;
  return RowEvidence(
    value: reject == RowReject.none ? number : null,
    best: number,
    margin: best.margin,
    lead: lead,
    reject: reject,
    corners: [
      frame.toImage(left + lean, cy - h / 2),
      frame.toImage(right + lean, cy - h / 2),
      frame.toImage(right - lean, cy + h / 2),
      frame.toImage(left - lean, cy + h / 2),
    ],
  );
}

/// Turns the ink map into 0 (background) … 1 (ink), relative to the darkest
/// strokes of [row]. Digits under a reflection are up to twice as dark as the
/// others, so the cut-off is low. Null if the row holds nothing dark.
Float64List? _threshold(Float64List ink, _Row row) {
  final y0 = ((row.centerY - row.height / 2 - _top) * _scale).round();
  final y1 = ((row.centerY + row.height / 2 - _top) * _scale).round();
  final x0 = ((_digitsRight - row.width - row.pitch - _left) * _scale).round();
  final x1 = ((_digitsRight - _left) * _scale).round();
  final values = [
    for (var y = y0; y < y1; y++)
      for (var x = x0; x < x1; x++) ink[y * _mapWidth + x],
  ]..sort();
  final dark = values[(values.length * 0.92).floor()];
  if (dark < 0.1) return null;
  final out = Float64List(ink.length);
  for (var i = 0; i < ink.length; i++) {
    out[i] = ((ink[i] / dark - 0.2) / 0.25).clamp(0.0, 1.0);
  }
  return out;
}

/// Mean ink in [area] of the digit cell whose left edge is [left].
double _meanInk(
  Float64List ink,
  double left,
  double cy,
  double w,
  double h,
  double shear,
  (double, double, double, double) area,
) {
  const n = 5;
  final (x0, y0, x1, y1) = area;
  var sum = 0.0;
  for (var j = 0; j < n; j++) {
    final fy = y0 + (y1 - y0) * (j + 0.5) / n - 0.5;
    final py = ((cy + fy * h - _top) * _scale).round();
    if (py < 0 || py >= _mapHeight) continue;
    for (var i = 0; i < n; i++) {
      final x = left + (x0 + (x1 - x0) * (i + 0.5) / n) * w - shear * fy * h;
      final px = ((x - _left) * _scale).round();
      if (px >= 0 && px < _mapWidth) sum += ink[py * _mapWidth + px];
    }
  }
  return sum / (n * n);
}

/// Best number for one position of the digit grid.
///
/// The score counts ink covered by lit segments and charges for their area, so
/// it peaks only where the segments sit exactly on the strokes.
({double score, int value, double margin}) _fit(
  Float64List ink,
  _Row row,
  double dx,
  double dy,
  double zoom,
  double shear,
) {
  final h = row.height * zoom, w = row.width * zoom;
  final cy = row.centerY + dy;
  var score = 0.0, margin = double.infinity;
  var value = 0, factor = 1;
  for (var cell = 0; cell < 3; cell++) {
    final left = _digitsRight + dx - w - cell * row.pitch * zoom;
    final levels = [
      for (final s in _segments) _meanInk(ink, left, cy, w, h, shear, s),
    ];
    var best = double.negativeInfinity, bestMargin = 0.0, digit = 0;
    if (cell == 2) {
      // The hundreds digit may be absent. Dropping a "1" would turn 165 into a
      // believable 65, so the area around it must be empty too. Only the upper
      // half is checked: the OK badge can touch the lower one.
      var darkest = 0.0;
      for (final x in const [0.55, 0.7, 0.85, 1.0]) {
        final area = (x, 0.14, x + 0.2, 0.45);
        darkest = math.max(darkest, _meanInk(ink, left, cy, w, h, shear, area));
      }
      best = 0;
      bestMargin = 1 - 2 * darkest;
    }
    for (final MapEntry(key: bits, value: d) in _patterns.entries) {
      // Only SYS can reach 200; next to PULSE the OK badge may resemble a 2.
      if (cell == 2 && d != 1 && !(d == 2 && row == _rows.first)) continue;
      var fit = 0.0, minOn = 1.0, maxOff = 0.0;
      for (var s = 0; s < levels.length; s++) {
        if (bits >> s & 1 == 1) {
          fit += 3 * levels[s] - 1;
          minOn = math.min(minOn, levels[s]);
        } else {
          maxOff = math.max(maxOff, levels[s]);
        }
      }
      if (fit > best) {
        best = fit;
        bestMargin = minOn - maxOff;
        digit = d;
      }
    }
    score += best;
    margin = math.min(margin, bestMargin);
    value += digit * factor;
    factor *= 10;
  }
  return (score: score, value: value, margin: margin);
}
