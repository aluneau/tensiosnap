import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tension/ui/home_screen.dart';

import 'test_helpers.dart';

void main() {
  sqfliteFfiInit();
  setUpAll(() => initializeDateFormatting());

  for (final (locale, notice, policy) in const [
    ('en', 'not a medical device', 'Privacy policy'),
    ('fr', "n'est pas un dispositif médical", 'Politique de confidentialité'),
  ]) {
    testWidgets('notice and privacy policy in $locale', (tester) async {
      final repo = await openTestRepo();
      addTearDown(repo.close);
      useTallSurface(tester);
      await pumpTestApp(
        tester,
        repo: repo,
        locale: Locale(locale),
        home: const HomeScreen(),
      );
      await tester.tap(find.byIcon(Icons.info_outline));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(notice), findsOneWidget);
      expect(find.text(policy), findsOneWidget);
    });
  }
}
