import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/data/reading_repository.dart';
import 'package:tension/ui/confirm_screen.dart';
import 'package:tension/ui/home_screen.dart';

import 'test_helpers.dart';

void main() {
  sqfliteFfiInit();
  setUpAll(() => initializeDateFormatting());

  late ReadingRepository repo;
  setUp(() async => repo = await openTestRepo());
  tearDown(() => repo.close());

  Future<FakeLiveScanner> open(
    WidgetTester tester, {
    bool denied = false,
    Locale locale = const Locale('en'),
  }) async {
    final camera = FakeLiveScanner(denied: denied);
    tester.view.physicalSize = const Size(1179, 2556); // iPhone 15
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpTestApp(
      tester,
      repo: repo,
      locale: locale,
      camera: camera,
      home: const HomeScreen(),
    );
    await tester.tap(find.byIcon(Icons.photo_camera));
    await tester.pumpAndSettle();
    return camera;
  }

  testWidgets('counts to 3/3, then opens the confirmation screen', (
    tester,
  ) async {
    final camera = await open(tester);
    expect(find.text('0/3'), findsOneWidget);

    camera.send(136, 94, null);
    await tester.pump();
    expect(find.text('0/3'), findsOneWidget);
    expect(find.text('136?'), findsOneWidget);

    camera.send(136, 94, null);
    camera.send(136, 94, null);
    await tester.pump();
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text('136'), findsOneWidget);
    expect(find.text('Continue with 2/3'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      camera.send(136, 94, 73);
    }
    await tester.pump();
    expect(find.text('3/3 OK'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(ConfirmScreen), findsOneWidget);
    expect(find.text('136'), findsOneWidget);
    expect(find.text('94'), findsOneWidget);
    expect(find.text('73'), findsOneWidget);
    expect(camera.disposed, isTrue);
    expect(await repo.getAll(), isEmpty); // nothing saved without the user
  });

  testWidgets('continues with the values found so far', (tester) async {
    final camera = await open(tester);
    for (var i = 0; i < 3; i++) {
      camera.send(136, 94, null);
    }
    await tester.pump();
    await tester.tap(find.text('Continue with 2/3'));
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmScreen), findsOneWidget);
    expect(find.text('94'), findsOneWidget);
    expect(find.text('73'), findsNothing);
  });

  testWidgets('without camera permission the values can be typed', (
    tester,
  ) async {
    await open(tester, denied: true, locale: const Locale('fr'));
    expect(find.textContaining("n'a pas accès"), findsOneWidget);
    await tester.tap(find.text('Saisir les valeurs'));
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmScreen), findsOneWidget);
  });

  testWidgets('releases the camera in the background', (tester) async {
    final camera = await open(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(camera.disposed, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('0/3'), findsOneWidget);
  });
}
