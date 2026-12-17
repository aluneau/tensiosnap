/// Plausibility ranges shared by the confirm screen (same as the OCR parser,
/// see PLAN.md).
class ValueRange {
  const ValueRange(this.min, this.max);

  final int min;
  final int max;

  bool contains(int v) => v >= min && v <= max;
}

const systolicRange = ValueRange(60, 260);
const diastolicRange = ValueRange(30, 160);
const pulseRange = ValueRange(30, 220);

enum ValueError { required, outOfRange, systolicNotAboveDiastolic }

/// Validates a single numeric field.
ValueError? validateValue(String? text, ValueRange range) {
  final trimmed = text?.trim() ?? '';
  if (trimmed.isEmpty) return ValueError.required;
  final value = int.tryParse(trimmed);
  if (value == null || !range.contains(value)) return ValueError.outOfRange;
  return null;
}

/// Validates the systolic field, including the SYS > DIA rule when the
/// diastolic value is itself valid.
ValueError? validateSystolic(String? sysText, String? diaText) {
  final own = validateValue(sysText, systolicRange);
  if (own != null) return own;
  if (validateValue(diaText, diastolicRange) != null) return null;
  final sys = int.parse(sysText!.trim());
  final dia = int.parse(diaText!.trim());
  return sys > dia ? null : ValueError.systolicNotAboveDiastolic;
}
