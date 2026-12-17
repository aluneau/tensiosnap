/// Which arm the blood-pressure reading was taken on.
enum Arm {
  left,
  right;

  /// Parses `'left'` / `'right'`; throws [ArgumentError] otherwise.
  static Arm fromName(String name) => Arm.values.firstWhere(
    (a) => a.name == name,
    orElse: () => throw ArgumentError.value(name, 'name', 'Unknown arm'),
  );
}

/// A single blood-pressure measurement.
class Reading {
  const Reading({
    this.id,
    required this.takenAt,
    required this.systolic,
    required this.diastolic,
    required this.pulse,
    required this.arm,
    this.note,
  });

  final int? id;
  final DateTime takenAt;
  final int systolic;
  final int diastolic;
  final int pulse;
  final Arm arm;
  final String? note;

  static const _unset = Object();

  /// Returns a copy with the given fields replaced. Pass `id: null` or
  /// `note: null` explicitly to clear those nullable fields.
  Reading copyWith({
    Object? id = _unset,
    DateTime? takenAt,
    int? systolic,
    int? diastolic,
    int? pulse,
    Arm? arm,
    Object? note = _unset,
  }) {
    return Reading(
      id: identical(id, _unset) ? this.id : id as int?,
      takenAt: takenAt ?? this.takenAt,
      systolic: systolic ?? this.systolic,
      diastolic: diastolic ?? this.diastolic,
      pulse: pulse ?? this.pulse,
      arm: arm ?? this.arm,
      note: identical(note, _unset) ? this.note : note as String?,
    );
  }

  /// Database representation. `takenAt` is stored as milliseconds since epoch.
  /// The `id` key is omitted when null so SQLite assigns one on insert.
  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'taken_at': takenAt.millisecondsSinceEpoch,
    'systolic': systolic,
    'diastolic': diastolic,
    'pulse': pulse,
    'arm': arm.name,
    'note': note,
  };

  factory Reading.fromMap(Map<String, Object?> map) => Reading(
    id: map['id'] as int?,
    takenAt: DateTime.fromMillisecondsSinceEpoch(map['taken_at'] as int),
    systolic: map['systolic'] as int,
    diastolic: map['diastolic'] as int,
    pulse: map['pulse'] as int,
    arm: Arm.fromName(map['arm'] as String),
    note: map['note'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is Reading &&
      other.id == id &&
      other.takenAt == takenAt &&
      other.systolic == systolic &&
      other.diastolic == diastolic &&
      other.pulse == pulse &&
      other.arm == arm &&
      other.note == note;

  @override
  int get hashCode =>
      Object.hash(id, takenAt, systolic, diastolic, pulse, arm, note);

  @override
  String toString() =>
      'Reading(id: $id, takenAt: $takenAt, $systolic/$diastolic, '
      'pulse: $pulse, arm: ${arm.name}, note: $note)';
}
