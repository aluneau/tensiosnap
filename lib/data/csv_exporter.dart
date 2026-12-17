import 'dart:io';
import 'dart:ui' show Rect;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/reading.dart';

const csvHeader = 'datetime,systolic,diastolic,pulse,arm,note';
const _eol = '\r\n';

/// Converts [readings] to an RFC 4180 CSV document (CRLF line endings,
/// trailing CRLF after the last record). Readings are written in the order given.
String readingsToCsv(List<Reading> readings) {
  final buf = StringBuffer()
    ..write(csvHeader)
    ..write(_eol);
  for (final r in readings) {
    buf
      ..write(formatIso8601WithOffset(r.takenAt))
      ..write(',')
      ..write(r.systolic)
      ..write(',')
      ..write(r.diastolic)
      ..write(',')
      ..write(r.pulse)
      ..write(',')
      ..write(r.arm.name)
      ..write(',')
      ..write(_quoteField(r.note))
      ..write(_eol);
  }
  return buf.toString();
}

/// Formats [dt] in local time as `YYYY-MM-DDTHH:MM:SS±HH:MM`.
/// A UTC [dt] is converted to local time first.
String formatIso8601WithOffset(DateTime dt) {
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-'
      '${two(local.day)}T${two(local.hour)}:${two(local.minute)}:'
      '${two(local.second)}${formatUtcOffset(local.timeZoneOffset)}';
}

/// Formats a UTC offset as `±HH:MM` (e.g. `+01:00`, `-03:30`, `+00:00`).
String formatUtcOffset(Duration offset) {
  String two(int n) => n.toString().padLeft(2, '0');
  final sign = offset.isNegative ? '-' : '+';
  final abs = offset.abs();
  return '$sign${two(abs.inHours)}:${two(abs.inMinutes.remainder(60))}';
}

/// File name for an export made on [date]: `tension_YYYY-MM-DD.csv`.
String csvFileName(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'tension_${date.year.toString().padLeft(4, '0')}-'
      '${two(date.month)}-${two(date.day)}.csv';
}

String _quoteField(String? value) {
  if (value == null || value.isEmpty) return '';
  final needsQuotes =
      value.contains(RegExp(r'[",\r\n]')) ||
      value.startsWith(' ') ||
      value.endsWith(' ');
  if (!needsQuotes) return value;
  return '"${value.replaceAll('"', '""')}"';
}

/// Writes [readings] to `tension_YYYY-MM-DD.csv` in the temp directory and
/// opens the OS share sheet. On iPad, pass [sharePositionOrigin] (the
/// bounds of the button that triggered the export) so the popover anchors.
Future<ShareResult> exportAndShare(
  List<Reading> readings, {
  Rect? sharePositionOrigin,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, csvFileName(DateTime.now())));
  await file.writeAsString(readingsToCsv(readings), flush: true);
  return SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'text/csv')],
      subject: p.basename(file.path),
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
}
