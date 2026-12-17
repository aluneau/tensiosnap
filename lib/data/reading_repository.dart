import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/reading.dart';

/// SQLite-backed storage for [Reading]s.
class ReadingRepository {
  ReadingRepository._(this._db);

  final Database _db;

  static const table = 'readings';
  static const _version = 1;

  /// Opens (creating if needed) the database at [path] using [factory].
  /// Use `inMemoryDatabasePath` with `databaseFactoryFfi` in tests.
  static Future<ReadingRepository> create(
    DatabaseFactory factory,
    String path,
  ) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $table (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              taken_at INTEGER NOT NULL,
              systolic INTEGER NOT NULL,
              diastolic INTEGER NOT NULL,
              pulse INTEGER NOT NULL,
              arm TEXT NOT NULL,
              note TEXT
            )
          ''');
          await db.execute(
            'CREATE INDEX idx_${table}_taken_at ON $table (taken_at)',
          );
        },
      ),
    );
    return ReadingRepository._(db);
  }

  /// Opens the app's default database (`tension.db`) with the platform sqflite.
  static Future<ReadingRepository> open() async {
    final dir = await databaseFactory.getDatabasesPath();
    return create(databaseFactory, p.join(dir, 'tension.db'));
  }

  /// Inserts [reading] and returns it with its newly assigned id.
  Future<Reading> insert(Reading reading) async {
    final map = reading.toMap()..remove('id');
    final id = await _db.insert(table, map);
    return reading.copyWith(id: id);
  }

  /// Updates an existing reading (must have an id). Returns rows affected.
  Future<int> update(Reading reading) {
    final id = reading.id;
    if (id == null) {
      throw ArgumentError.value(reading, 'reading', 'Reading has no id');
    }
    return _db.update(
      table,
      reading.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes the reading with [id]. Returns rows affected.
  Future<int> delete(int id) =>
      _db.delete(table, where: 'id = ?', whereArgs: [id]);

  /// All readings, oldest first.
  Future<List<Reading>> getAll() async {
    final rows = await _db.query(table, orderBy: 'taken_at ASC, id ASC');
    return rows.map(Reading.fromMap).toList();
  }

  /// Readings with `from <= takenAt <= to`, oldest first.
  /// A null [from] means "since the beginning".
  Future<List<Reading>> getBetween(DateTime? from, DateTime to) async {
    final rows = await _db.query(
      table,
      where: from == null ? 'taken_at <= ?' : 'taken_at >= ? AND taken_at <= ?',
      whereArgs: [
        if (from != null) from.millisecondsSinceEpoch,
        to.millisecondsSinceEpoch,
      ],
      orderBy: 'taken_at ASC, id ASC',
    );
    return rows.map(Reading.fromMap).toList();
  }

  /// The most recent reading, or null if there are none.
  Future<Reading?> latest() async {
    final rows = await _db.query(
      table,
      orderBy: 'taken_at DESC, id DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : Reading.fromMap(rows.first);
  }

  Future<void> close() => _db.close();
}
