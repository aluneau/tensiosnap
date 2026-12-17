import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'scan/camera_live_scanner.dart';
import 'state/mlkit_scanner.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Date symbols for every locale, used by intl DateFormat (fr/en).
  await initializeDateFormatting();
  runApp(
    ProviderScope(
      overrides: [mlKitScannerOverride, cameraScannerOverride],
      child: const TensionApp(),
    ),
  );
}

class TensionApp extends StatelessWidget {
  const TensionApp({super.key, this.locale});

  /// Forces a locale (tests); null follows the device.
  final Locale? locale;

  static ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.red,
      brightness: brightness,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      locale: locale,
      // Material/Cupertino/Widgets delegates come from material_ui (the
      // flutter_localizations Global*Localizations are deprecated and do not
      // localize material_ui widgets).
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const HomeScreen(),
    );
  }
}
