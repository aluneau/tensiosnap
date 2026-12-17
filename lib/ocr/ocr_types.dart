import 'dart:ui' show Rect;

/// A piece of recognised text and its bounding box in image coordinates.
class OcrElement {
  const OcrElement({required this.text, required this.box});

  final String text;
  final Rect box;

  @override
  String toString() => 'OcrElement("$text", $box)';
}

/// How much the parser trusts its result.
enum OcrConfidence {
  /// All three values found via labels and plausible.
  high,

  /// Some values found or found by layout fallback.
  partial,

  /// Nothing usable found.
  none,
}

/// Values extracted from a monitor photo. Any field may be null.
class OcrResult {
  const OcrResult({
    this.systolic,
    this.diastolic,
    this.pulse,
    required this.confidence,
  });

  const OcrResult.empty()
    : systolic = null,
      diastolic = null,
      pulse = null,
      confidence = OcrConfidence.none;

  /// Confidence follows from how many values were read.
  factory OcrResult.of(int? systolic, int? diastolic, int? pulse) {
    final found = [systolic, diastolic, pulse].nonNulls.length;
    return OcrResult(
      systolic: systolic,
      diastolic: diastolic,
      pulse: pulse,
      confidence: switch (found) {
        3 => OcrConfidence.high,
        0 => OcrConfidence.none,
        _ => OcrConfidence.partial,
      },
    );
  }

  final int? systolic;
  final int? diastolic;
  final int? pulse;
  final OcrConfidence confidence;

  @override
  bool operator ==(Object other) =>
      other is OcrResult &&
      other.systolic == systolic &&
      other.diastolic == diastolic &&
      other.pulse == pulse &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(systolic, diastolic, pulse, confidence);

  @override
  String toString() =>
      'OcrResult($systolic/$diastolic, pulse: $pulse, ${confidence.name})';
}

/// Plausible ranges (inclusive). Anything outside is treated as a misread.
const int kSysMin = 60, kSysMax = 260;
const int kDiaMin = 30, kDiaMax = 160;
const int kPulseMin = 30, kPulseMax = 220;
