import '../models/reading.dart';
import '../state/reading_validation.dart';
import 'csv_exporter.dart' show csvHeader;

/// The file has no header with the columns of an export.
class NotAnExportException implements Exception {}

/// Content of an imported file.
class CsvImport {
  const CsvImport(this.readings, this.badLines);

  final List<Reading> readings;

  /// Line numbers, from 1, of the rows that could not be read.
  final List<int> badLines;
}

/// Reads a CSV made by the app's export, also after a spreadsheet saved it
/// again: `;` separators, a byte-order mark, other line endings or reordered
/// columns are accepted. Rows with missing or implausible values are reported
/// in [CsvImport.badLines], never guessed.
CsvImport parseReadingsCsv(String text) {
  final content = text.startsWith('\uFEFF') ? text.substring(1) : text;
  final firstLine = content.split(RegExp(r'[\r\n]')).first;
  final separator = firstLine.contains(';') ? ';' : ',';
  final rows = _rows(content, separator);
  if (rows.isEmpty) throw NotAnExportException();

  final header = [
    for (final name in rows.first.fields) name.trim().toLowerCase(),
  ];
  final columns = {
    for (final name in csvHeader.split(',')) name: header.indexOf(name),
  };
  // Only the note may be missing.
  if (columns.entries.any((c) => c.key != 'note' && c.value < 0)) {
    throw NotAnExportException();
  }

  final readings = <Reading>[];
  final badLines = <int>[];
  for (final (:line, :fields) in rows.skip(1)) {
    if (fields.every((f) => f.trim().isEmpty)) continue;
    String field(String name) {
      final i = columns[name]!;
      return i < 0 || i >= fields.length ? '' : fields[i];
    }

    final reading = _reading(field);
    reading == null ? badLines.add(line) : readings.add(reading);
  }
  return CsvImport(readings, badLines);
}

Reading? _reading(String Function(String) field) {
  final sys = field('systolic'), dia = field('diastolic');
  final pulse = field('pulse');
  if (validateSystolic(sys, dia) != null ||
      validateValue(dia, diastolicRange) != null ||
      validateValue(pulse, pulseRange) != null) {
    return null;
  }
  final takenAt = _date(field('datetime').trim());
  final arm = Arm.values.asNameMap()[field('arm').trim().toLowerCase()];
  if (takenAt == null || arm == null) return null;
  final note = field('note').trim();
  return Reading(
    takenAt: takenAt,
    systolic: int.parse(sys.trim()),
    diastolic: int.parse(dia.trim()),
    pulse: int.parse(pulse.trim()),
    arm: arm,
    note: note.isEmpty ? null : note,
  );
}

final _iso = RegExp(
  r'^(\d{4})-(\d\d)-(\d\d)[T ]([01]\d|2[0-3]):[0-5]\d(:[0-5]\d(\.\d+)?)?'
  r'(Z|[+-]\d\d:?\d\d)?$',
);

DateTime? _date(String text) {
  final m = _iso.firstMatch(text);
  if (m == null) return null;
  // DateTime.parse turns 31 February into 3 March: refuse it instead.
  final month = int.parse(m[2]!), day = int.parse(m[3]!);
  final check = DateTime.utc(int.parse(m[1]!), month, day);
  if (check.month != month || check.day != day) return null;
  return DateTime.tryParse(text)?.toLocal();
}

/// Splits RFC 4180 text into rows, with the line on which each one starts.
List<({int line, List<String> fields})> _rows(String text, String separator) {
  final rows = <({int line, List<String> fields})>[];
  var fields = <String>[];
  final field = StringBuffer();
  var quoted = false, line = 1, start = 1;

  void endField() {
    fields.add(field.toString());
    field.clear();
  }

  void endRow() {
    endField();
    if (fields.length > 1 || fields.single.trim().isNotEmpty) {
      rows.add((line: start, fields: fields));
    }
    fields = [];
  }

  final s = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '\n') line++;
    if (quoted) {
      if (c != '"') {
        field.write(c);
      } else if (i + 1 < s.length && s[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && field.isEmpty) {
      quoted = true;
    } else if (c == separator) {
      endField();
    } else if (c == '\n') {
      endRow();
      start = line;
    } else {
      field.write(c);
    }
  }
  if (field.isNotEmpty || fields.isNotEmpty) endRow();
  return rows;
}
