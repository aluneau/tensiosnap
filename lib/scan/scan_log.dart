import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Records why each frame was accepted or rejected, to improve the reader.
///
/// Off in normal builds: needs `--dart-define=SCAN_DIAG=true`. It stays on the
/// phone, in Library/Caches/scan_diag, holds no pictures, and is fetched with
/// `xcrun devicectl device copy from`.
class ScanLog {
  ScanLog._();

  static const enabled = bool.fromEnvironment('SCAN_DIAG');
  static IOSink? _sink;

  static Future<void> open(Map<String, Object?> header) async {
    if (!enabled) return;
    try {
      await close();
      final cache = await getApplicationCacheDirectory();
      final dir = await Directory('${cache.path}/scan_diag')
          .create(recursive: true);
      final name = DateTime.now().toIso8601String().replaceAll(':', '-');
      _sink = File('${dir.path}/$name.jsonl').openWrite();
      add({'start': name, ...header});
    } catch (e) {
      debugPrint('ScanLog: $e');
    }
  }

  static void add(Map<String, Object?> entry) =>
      _sink?.writeln(jsonEncode(entry));

  static Future<void> close() async {
    final sink = _sink;
    _sink = null;
    await sink?.close();
  }
}
