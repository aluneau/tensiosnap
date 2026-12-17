import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/reading_repository.dart';
import '../models/reading.dart';

/// The app's SQLite repository, opened once and closed with the container.
/// Override in tests with an in-memory repository.
final readingRepositoryProvider = FutureProvider<ReadingRepository>((
  ref,
) async {
  final repo = await ReadingRepository.open();
  ref.onDispose(repo.close);
  return repo;
});

final sharedPreferencesProvider = FutureProvider<SharedPreferences>(
  (ref) => SharedPreferences.getInstance(),
);

final imagePickerProvider = Provider<ImagePicker>((ref) => ImagePicker());

/// Lets the user choose a file to import; null if cancelled. Not filtered by
/// type: some Android apps do not label CSV files as such.
final filePickerProvider = Provider<Future<XFile?> Function()>(
  (ref) => openFile,
);

/// Bumped after every insert/update/delete so reading lists refetch.
class ReadingsVersion extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final readingsVersionProvider = NotifierProvider<ReadingsVersion, int>(
  ReadingsVersion.new,
);

/// Time window shown on the results screen.
enum Period {
  days7(7),
  days30(30),
  days90(90),
  all(null);

  const Period(this.days);

  final int? days;

  /// Start of the window relative to [now]; null means "since the beginning".
  DateTime? since(DateTime now) =>
      days == null ? null : now.subtract(Duration(days: days!));
}

class PeriodNotifier extends Notifier<Period> {
  @override
  Period build() => Period.days30;

  void select(Period period) => state = period;
}

final periodProvider = NotifierProvider<PeriodNotifier, Period>(
  PeriodNotifier.new,
);

/// Upper bound used for period queries (readings may be dated slightly in the
/// future if the user edits the time).
final _farFuture = DateTime(9999);

/// Readings of the selected period, oldest first.
final readingsForPeriodProvider = FutureProvider<List<Reading>>((ref) async {
  ref.watch(readingsVersionProvider);
  final period = ref.watch(periodProvider);
  final repo = await ref.watch(readingRepositoryProvider.future);
  return repo.getBetween(period.since(DateTime.now()), _farFuture);
});

/// The most recent reading overall, or null.
final latestReadingProvider = FutureProvider<Reading?>((ref) async {
  ref.watch(readingsVersionProvider);
  final repo = await ref.watch(readingRepositoryProvider.future);
  return repo.latest();
});

/// Last arm used for a saved reading, persisted in shared preferences.
class LastArmNotifier extends AsyncNotifier<Arm> {
  static const prefsKey = 'last_arm';

  @override
  Future<Arm> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final name = prefs.getString(prefsKey);
    return Arm.values.firstWhere((a) => a.name == name, orElse: () => Arm.left);
  }

  Future<void> set(Arm arm) async {
    state = AsyncData(arm);
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(prefsKey, arm.name);
  }
}

final lastArmProvider = AsyncNotifierProvider<LastArmNotifier, Arm>(
  LastArmNotifier.new,
);
