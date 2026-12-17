import '../ocr/ocr_types.dart';
import '../ocr/seven_segment.dart';

/// One of the three numbers while scanning.
class FieldState {
  const FieldState({this.locked, this.tentative});

  /// The confirmed number.
  final int? locked;

  /// The number seen in the latest clear frame, not confirmed yet.
  final int? tentative;
}

class ScanState {
  const ScanState(this.fields, {this.complete = false});

  /// SYS, DIA, PULSE.
  final List<FieldState> fields;

  /// All three are confirmed and the current frame agrees with them.
  final bool complete;

  int get lockedCount => fields.where((f) => f.locked != null).length;

  OcrResult get result =>
      OcrResult.of(fields[0].locked, fields[1].locked, fields[2].locked);
}

/// Combines camera frames into one reading.
///
/// A number is confirmed only after several clear reads that all agree.
/// Consecutive frames are nearly the same picture, so they must also cover some
/// time and more than one view. A wrong number that every frame agrees on (for
/// instance behind a fixed reflection) cannot be detected here; that is what
/// the confirmation screen is for.
class ScanTracker {
  static const _window = Duration(seconds: 4);
  static const _minReads = 3;
  static const _minSpan = Duration(milliseconds: 600);

  /// Without any movement (phone on a stand), ask for more reads instead.
  static const _minStillReads = 6;
  static const _minStillSpan = Duration(seconds: 2);

  static const _labelsLost = Duration(seconds: 3);

  final _rows = [_RowTrack(), _RowTrack(), _RowTrack()];
  Duration? _lastLocated;
  int _blankFrames = 0;

  void reset() {
    for (final r in _rows) {
      r.clear();
    }
    _blankFrames = 0;
  }

  /// Adds a frame taken at [at]. [display] is null if it was not found.
  ScanState add(Duration at, DisplayReading? display) {
    if (display == null) {
      final last = _lastLocated;
      if (last != null && at - last > _labelsLost) reset();
      return _state(false);
    }
    _lastLocated = at;

    // A single number is the cuff pressure, the clock or a display that is
    // switching, not a finished measurement.
    if (display.rows.where((r) => !r.isBlank).length < 2) {
      if (++_blankFrames >= 3) reset();
      return _state(false);
    }
    _blankFrames = 0;

    // The display now shows something else: never mix two measurements.
    var changed = false;
    for (final (i, row) in _rows.indexed) {
      final value = display.rows[i].value;
      if (row.locked == null || value == null) continue;
      row.contradictions = value == row.locked ? 0 : row.contradictions + 1;
      if (row.contradictions >= 2) changed = true;
    }
    if (changed) reset();

    for (final (i, row) in _rows.indexed) {
      row.add(_Read(at, display.rows[i], display.frame));
      row.reads.removeWhere((r) => at - r.at > _window);
      row.locked ??= _confirmed(row.reads);
    }
    final sys = _rows[0].locked, dia = _rows[1].locked;
    if (sys != null && dia != null && sys <= dia) reset();

    var agree = 0, disagree = 0;
    for (final (i, row) in _rows.indexed) {
      final value = display.rows[i].value;
      if (value == null) continue;
      value == row.locked ? agree++ : disagree++;
    }
    return _state(agree >= 2 && disagree == 0);
  }

  static int? _confirmed(List<_Read> reads) {
    final clear = [
      for (final r in reads)
        if (r.row.value != null) r,
    ];
    if (clear.length < _minReads) return null;
    final value = clear.first.row.value;
    if (clear.any((r) => r.row.value != value)) return null;
    // Unclear frames cannot confirm anything, but they raise doubt when they
    // keep suggesting the same other number. Random guesses from blur do not.
    final doubts = <int, int>{};
    for (final r in reads) {
      final best = r.row.best;
      if (r.row.value != null || best == null || best == value) continue;
      final count = doubts[best] = (doubts[best] ?? 0) + 1;
      if (count >= clear.length) return null;
    }

    final span = clear.last.at - clear.first.at;
    final moved = clear.any((r) => _isOtherView(clear.first.frame, r.frame));
    final enough =
        (moved && span >= _minSpan) ||
        (clear.length >= _minStillReads && span >= _minStillSpan);
    return enough ? value : null;
  }

  static bool _isOtherView(DisplayFrame a, DisplayFrame b) {
    final unit = a.down.distance;
    return (a.origin - b.origin).distance > 0.05 * unit ||
        (b.down.distance / unit - 1).abs() > 0.03 ||
        (a.down.direction - b.down.direction).abs() > 0.026; // 1.5°
  }

  ScanState _state(bool consistent) {
    final fields = [
      for (final r in _rows)
        FieldState(locked: r.locked, tentative: r.lastClear),
    ];
    return ScanState(
      fields,
      complete: consistent && fields.every((f) => f.locked != null),
    );
  }
}

class _Read {
  const _Read(this.at, this.row, this.frame);
  final Duration at;
  final RowEvidence row;
  final DisplayFrame frame;
}

class _RowTrack {
  final reads = <_Read>[];
  int? locked;
  int contradictions = 0;

  int? get lastClear {
    for (final r in reads.reversed) {
      if (r.row.value != null) return r.row.value;
    }
    return null;
  }

  void add(_Read read) => reads.add(read);

  void clear() {
    reads.clear();
    locked = null;
    contradictions = 0;
  }
}
