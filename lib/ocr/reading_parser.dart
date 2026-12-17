/// Turns raw OCR elements from a photo of a blood-pressure monitor into
/// systolic / diastolic / pulse values.
///
/// Pure Dart: no plugin imports, so it is fully unit-testable.
///
/// Strategy (see PLAN.md, "OCR parser strategy"):
/// 1. Split elements into word tokens (multi-line text, spaces), normalise
///    seven-segment confusables on digit-like tokens and merge digit tokens
///    that sit next to each other on the same line ("1" + "10" -> "110").
/// 2. Anchor on the `SYS` / `DIA` / `PULSE` labels (fuzzy) and take the number
///    to the right of each label whose vertical band is closest.
/// 3. Fill missing fields by layout: big 2–3 digit numbers sorted top-down.
/// 4. Apply plausibility ranges and SYS > DIA.
library;

import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'ocr_types.dart';

/// Plausible ranges (inclusive).
const int kSysMin = 60, kSysMax = 260;
const int kDiaMin = 30, kDiaMax = 160;
const int kPulseMin = 30, kPulseMax = 220;

/// Parses OCR [elements] into a reading. Never throws.
OcrResult parseReading(List<OcrElement> elements) {
  final tokens = <_Token>[];
  for (final e in elements) {
    tokens.addAll(_tokenize(e));
  }
  if (tokens.isEmpty) return const OcrResult.empty();

  final labels = <_Label>[];
  final rawNumbers = <_Num>[];
  for (final t in tokens) {
    final field = _matchLabel(t.text);
    if (field != null) {
      labels.add(_Label(field, t.box));
      continue;
    }
    final digits = normalizeDigits(t.text);
    if (digits != null) rawNumbers.add(_Num(digits, t.box));
  }

  final numbers = _mergeAdjacent(rawNumbers);

  // Candidate readings: 2–3 digits, no leading zero, not tiny.
  var candidates = numbers
      .where((n) => n.digits.length >= 2 && n.digits.length <= 3)
      .where((n) => !n.digits.startsWith('0'))
      .toList();
  if (candidates.isEmpty) return const OcrResult.empty();
  final tallest = candidates.map((n) => n.box.height).reduce(math.max);
  candidates = candidates.where((n) => n.box.height >= 0.4 * tallest).toList();

  // --- 1. Label anchoring -------------------------------------------------
  final byLabel = <_Field, _Num>{};
  final pairs = <(_Label, _Num, double)>[];
  for (final l in labels) {
    for (final n in candidates) {
      final cost = _anchorCost(l.box, n.box);
      if (cost != null) pairs.add((l, n, cost));
    }
  }
  pairs.sort((a, b) => a.$3.compareTo(b.$3));
  final usedNums = <_Num>{};
  for (final (label, number, _) in pairs) {
    if (byLabel.containsKey(label.field) || usedNums.contains(number)) {
      continue;
    }
    byLabel[label.field] = number;
    usedNums.add(number);
  }

  // --- 2. Layout fallback -------------------------------------------------
  final byLayout = <_Field, _Num>{};
  if (byLabel.length < 3) {
    var layout = List<_Num>.of(candidates);
    if (layout.length > 3) {
      layout.sort((a, b) => b.box.height.compareTo(a.box.height));
      layout = layout.sublist(0, 3);
    }
    layout.sort((a, b) => a.box.center.dy.compareTo(b.box.center.dy));
    for (var i = 0; i < layout.length; i++) {
      final field = _Field.values[i];
      if (byLabel.containsKey(field) || usedNums.contains(layout[i])) continue;
      byLayout[field] = layout[i];
    }
  }

  int? valueOf(_Field f) =>
      int.tryParse((byLabel[f] ?? byLayout[f])?.digits ?? '');

  // --- 3. Plausibility ----------------------------------------------------
  int? sys = _inRange(valueOf(_Field.sys), kSysMin, kSysMax);
  int? dia = _inRange(valueOf(_Field.dia), kDiaMin, kDiaMax);
  final pulse = _inRange(valueOf(_Field.pulse), kPulseMin, kPulseMax);
  if (sys != null && dia != null && sys <= dia) {
    sys = null;
    dia = null;
  }

  if (sys == null && dia == null && pulse == null) {
    return const OcrResult.empty();
  }
  final allByLabel =
      sys != null &&
      dia != null &&
      pulse != null &&
      byLabel.length == 3 &&
      byLayout.isEmpty;
  return OcrResult(
    systolic: sys,
    diastolic: dia,
    pulse: pulse,
    confidence: allByLabel ? OcrConfidence.high : OcrConfidence.partial,
  );
}

/// Seven-segment confusables -> digit.
const Map<String, String> _confusables = {
  'O': '0', 'o': '0', 'D': '0', 'Q': '0', //
  'l': '1', 'I': '1', 'i': '1', '|': '1', '!': '1',
  'Z': '2', 'z': '2',
  'S': '5', 's': '5',
  'G': '6', 'b': '6',
  'T': '7',
  'B': '8',
  'g': '9', 'q': '9',
};

const String _edgePunctuation = '.,:;\'"`-_()[]{}';

/// Normalises a token that looks like a number into its digits, or returns
/// null when the token is not digit-like (contains a character that is
/// neither a digit nor a seven-segment confusable, or has more than 3 digits).
///
/// Inner spaces are removed ("1 10" -> "110"); edge punctuation is stripped.
String? normalizeDigits(String text) {
  var s = text.replaceAll(RegExp(r'\s+'), '');
  var start = 0, end = s.length;
  while (start < end && _edgePunctuation.contains(s[start])) {
    start++;
  }
  while (end > start && _edgePunctuation.contains(s[end - 1])) {
    end--;
  }
  s = s.substring(start, end);
  if (s.isEmpty || s.length > 3) return null;
  final out = StringBuffer();
  for (final ch in s.split('')) {
    if (_isDigit(ch)) {
      out.write(ch);
    } else if (_confusables.containsKey(ch)) {
      out.write(_confusables[ch]);
    } else {
      return null;
    }
  }
  return out.toString();
}

bool _isDigit(String ch) {
  final c = ch.codeUnitAt(0);
  return c >= 0x30 && c <= 0x39;
}

int? _inRange(int? v, int min, int max) =>
    v != null && v >= min && v <= max ? v : null;

// ---------------------------------------------------------------------------
// Tokenisation
// ---------------------------------------------------------------------------

class _Token {
  _Token(this.text, this.box);
  final String text;
  final Rect box;
}

/// Splits an element into word tokens. Multi-line text gets the box divided
/// evenly in height; words get a slice of the width proportional to their
/// character offset. Words that are all digit-like and separated only by
/// spaces stay as separate tokens: [_mergeAdjacent] re-joins them.
List<_Token> _tokenize(OcrElement e) {
  final lines = e.text
      .split(RegExp(r'[\r\n]+'))
      .where((l) => l.trim().isNotEmpty)
      .toList();
  if (lines.isEmpty) return const [];
  final result = <_Token>[];
  final lineH = e.box.height / lines.length;
  for (var li = 0; li < lines.length; li++) {
    final line = lines[li];
    final top = e.box.top + li * lineH;
    final len = line.length;
    for (final m in RegExp(r'\S+').allMatches(line)) {
      final left = e.box.left + e.box.width * m.start / len;
      final right = e.box.left + e.box.width * m.end / len;
      result.add(
        _Token(m.group(0)!, Rect.fromLTRB(left, top, right, top + lineH)),
      );
    }
  }
  return result;
}

// ---------------------------------------------------------------------------
// Numbers
// ---------------------------------------------------------------------------

class _Num {
  _Num(this.digits, this.box);
  final String digits;
  final Rect box;
}

/// Joins digit tokens that sit side by side on the same line with a small
/// gap, e.g. ML Kit splitting "110" into "1" and "10". Seven-segment "1"s
/// leave a wide gap, so the threshold is relative to the digit height.
List<_Num> _mergeAdjacent(List<_Num> input) {
  final nums = List<_Num>.of(input)
    ..sort((a, b) => a.box.left.compareTo(b.box.left));
  var merged = true;
  while (merged) {
    merged = false;
    outer:
    for (var i = 0; i < nums.length; i++) {
      for (var j = 0; j < nums.length; j++) {
        if (i == j) continue;
        final a = nums[i], b = nums[j];
        if (_canMerge(a, b)) {
          final m = _Num(a.digits + b.digits, a.box.expandToInclude(b.box));
          nums
            ..remove(a)
            ..remove(b)
            ..add(m)
            ..sort((x, y) => x.box.left.compareTo(y.box.left));
          merged = true;
          break outer;
        }
      }
    }
  }
  return nums;
}

/// Whether [b] directly follows [a] on the same line.
bool _canMerge(_Num a, _Num b) {
  if (a.digits.length + b.digits.length > 3) return false;
  if (a.digits.startsWith('0')) return false;
  final ha = a.box.height, hb = b.box.height;
  if (ha <= 0 || hb <= 0) return false;
  final maxH = math.max(ha, hb), minH = math.min(ha, hb);
  if (minH / maxH < 0.6) return false;
  final overlap =
      math.min(a.box.bottom, b.box.bottom) - math.max(a.box.top, b.box.top);
  if (overlap < 0.5 * minH) return false;
  final gap = b.box.left - a.box.right;
  return gap >= -0.3 * minH && gap <= 0.8 * maxH;
}

// ---------------------------------------------------------------------------
// Labels
// ---------------------------------------------------------------------------

enum _Field { sys, dia, pulse }

class _Label {
  _Label(this.field, this.box);
  final _Field field;
  final Rect box;
}

/// Folds letters/digits that OCR confuses inside label words.
String _foldLabel(String s) {
  final b = StringBuffer();
  for (final ch in s.toUpperCase().split('')) {
    b.write(switch (ch) {
      '5' || '\$' => 'S',
      '1' || 'L' || '|' || '!' => 'I',
      '0' || 'Q' || 'D' => 'O',
      '8' => 'B',
      'V' => 'U',
      _ => ch,
    });
  }
  return b.toString();
}

final Map<_Field, String> _labelTargets = {
  _Field.sys: _foldLabel('SYS'),
  _Field.dia: _foldLabel('DIA'),
  _Field.pulse: _foldLabel('PULSE'),
};

/// Fuzzy label match: "SYS", "5YS", "SY5", "DIA", "DlA", "D1A",
/// "PULSE", "PUL5E", "PULSE/min"...
_Field? _matchLabel(String text) {
  // "PULSE/min" -> "PULSE"; drop trailing punctuation.
  final word = text.split('/').first.replaceAll(RegExp(r'[^A-Za-z0-9|!$]'), '');
  if (word.length < 3 || word.length > 6) return null;
  // Needs at least one real letter that is not a digit confusable, so that a
  // number such as "515" never becomes a label.
  final hasRealLetter = word
      .split('')
      .any(
        (c) => RegExp('[A-Za-z]').hasMatch(c) && !_confusables.containsKey(c),
      );
  if (!hasRealLetter) return null;
  final folded = _foldLabel(word);
  for (final entry in _labelTargets.entries) {
    final target = entry.value;
    if ((folded.length - target.length).abs() > 1) continue;
    if (_levenshtein(folded, target) <= 1) return entry.key;
  }
  return null;
}

int _levenshtein(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final sub = prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      cur[j] = math.min(sub, math.min(prev[j] + 1, cur[j - 1] + 1));
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Cost of pairing a label with a number, or null if the number cannot belong
/// to that label (not to its right, or too far vertically).
///
/// On the Omron the label sits level with the top half of its number, so the
/// main cost is the distance from the label's vertical centre to the number's
/// vertical extent (0 when inside), with the centre distance as tie-breaker.
double? _anchorCost(Rect label, Rect number) {
  if (number.left < label.center.dx) return null;
  final cy = label.center.dy;
  final bandDist = cy < number.top
      ? number.top - cy
      : (cy > number.bottom ? cy - number.bottom : 0.0);
  if (bandDist > 0.75 * number.height) return null;
  final centerDist = (cy - number.center.dy).abs();
  // A far-away number on the same row is less likely than a close one.
  final dx = number.left - label.right;
  return bandDist + 0.1 * centerDist + 0.01 * math.max(0, dx);
}
