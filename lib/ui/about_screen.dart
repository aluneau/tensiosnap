import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Medical notice and privacy policy, available offline.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final language = l10n.localeName.startsWith('fr') ? 'fr' : 'en';
    return Scaffold(
      appBar: AppBar(title: Text(l10n.about)),
      body: SafeArea(
        child: SelectionArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.medicalNotice),
                ),
              ),
              const SizedBox(height: 16),
              FutureBuilder(
                future: rootBundle.loadString('docs/privacy/$language.md'),
                builder: (context, text) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in (text.data ?? '').split('\n'))
                      if (line.startsWith('# '))
                        Text(
                          line.substring(2),
                          style: theme.textTheme.headlineSmall,
                        )
                      else if (line.startsWith('## '))
                        Padding(
                          padding: const EdgeInsets.only(top: 16, bottom: 4),
                          child: Text(
                            line.substring(3),
                            style: theme.textTheme.titleMedium,
                          ),
                        )
                      else if (line.startsWith('- '))
                        Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 4),
                          child: Text('•  ${line.substring(2)}'),
                        )
                      else if (line.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(line),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
