import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/csv_exporter.dart';
import '../data/csv_importer.dart';
import '../l10n/app_localizations.dart';
import '../models/reading.dart';
import '../state/providers.dart';
import 'confirm_screen.dart';
import 'format.dart';
import 'widgets/bp_chart.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  /// Exports the period on screen, or everything if [all].
  Future<void> _export(
    BuildContext buttonContext,
    WidgetRef ref, {
    bool all = false,
  }) async {
    final l10n = AppLocalizations.of(buttonContext)!;
    final messenger = ScaffoldMessenger.of(buttonContext);
    Rect? origin;
    final box = buttonContext.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      origin = box.localToGlobal(Offset.zero) & box.size;
    }
    try {
      final readings = all
          ? await (await ref.read(readingRepositoryProvider.future)).getAll()
          : ref.read(readingsForPeriodProvider).value ?? const <Reading>[];
      if (readings.isEmpty) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(all ? l10n.noReadingsYet : l10n.nothingToExport),
          ),
        );
        return;
      }
      await exportAndShare(readings, sharePositionOrigin: origin);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric('$e'))));
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    try {
      final file = await ref.read(filePickerProvider)();
      if (file == null) return;
      // Thousands of readings fit in 1 MB: anything larger is another file.
      if (await file.length() > 5 * 1024 * 1024) throw NotAnExportException();
      final import = parseReadingsCsv(
        utf8.decode(await file.readAsBytes(), allowMalformed: true),
      );
      final repo = await ref.read(readingRepositoryProvider.future);
      final added = await repo.withoutDuplicates(import.readings);
      if (!context.mounted) return;

      final known = import.readings.length - added.length;
      final bad = import.badLines;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.importCsv),
          content: Text(
            [
              l10n.importNew(added.length),
              if (known > 0) l10n.importKnown(known),
              if (bad.isNotEmpty)
                l10n.importBad(
                  bad.length,
                  '${bad.take(5).join(', ')}${bad.length > 5 ? '…' : ''}',
                ),
            ].join('\n\n'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(added.isEmpty ? l10n.close : l10n.cancel),
            ),
            if (added.isNotEmpty)
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.importAction),
              ),
          ],
        ),
      );
      if (confirmed != true) return;
      await repo.insertAll(added);
      ref.read(readingsVersionProvider.notifier).bump();
      // The imported readings may be older than the period on screen.
      ref.read(periodProvider.notifier).select(Period.all);
      say(l10n.importDone(added.length));
    } on NotAnExportException {
      say(l10n.importNotAnExport);
    } catch (e) {
      say(l10n.errorGeneric('$e'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final period = ref.watch(periodProvider);
    final readings = ref.watch(readingsForPeriodProvider);

    String periodLabel(Period p) => switch (p) {
      Period.days7 => l10n.period7d,
      Period.days30 => l10n.period30d,
      Period.days90 => l10n.period90d,
      Period.all => l10n.periodAll,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.results),
        actions: [
          Builder(
            builder: (buttonContext) => IconButton(
              key: const Key('exportButton'),
              tooltip: l10n.exportCsv,
              icon: const Icon(Icons.ios_share),
              onPressed: () => _export(buttonContext, ref),
            ),
          ),
          Builder(
            builder: (buttonContext) => PopupMenuButton<VoidCallback>(
              key: const Key('moreButton'),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => _export(buttonContext, ref, all: true),
                  child: Text(l10n.exportAll),
                ),
                PopupMenuItem(
                  value: () => _import(buttonContext, ref),
                  child: Text(l10n.importCsv),
                ),
              ],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in Period.values)
                  ChoiceChip(
                    label: Text(periodLabel(p)),
                    selected: p == period,
                    onSelected: (_) =>
                        ref.read(periodProvider.notifier).select(p),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...readings.when(
            data: (list) => list.isEmpty
                ? [_EmptyState(message: l10n.noReadingsForPeriod)]
                : _content(context, list),
            loading: () => const [
              Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (e, _) => [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.errorGeneric('$e')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, List<Reading> readings) {
    final newestFirst = readings.reversed.toList();
    return [
      Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 16, 12),
          child: BpChart(readings: readings),
        ),
      ),
      _AveragesCard(readings: readings),
      const SizedBox(height: 8),
      for (final r in newestFirst) _ReadingTile(reading: r),
    ];
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(48),
      child: Column(
        children: [
          Icon(
            Icons.insights_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class _Averages {
  _Averages(List<Reading> rs)
    : count = rs.length,
      systolic = _avg(rs.map((r) => r.systolic)),
      diastolic = _avg(rs.map((r) => r.diastolic)),
      pulse = _avg(rs.map((r) => r.pulse));

  final int count;
  final int systolic;
  final int diastolic;
  final int pulse;

  static int _avg(Iterable<int> v) =>
      (v.fold<int>(0, (a, b) => a + b) / v.length).round();
}

class _AveragesCard extends StatelessWidget {
  const _AveragesCard({required this.readings});

  final List<Reading> readings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final all = _Averages(readings);
    final left = readings.where((r) => r.arm == Arm.left).toList();
    final right = readings.where((r) => r.arm == Arm.right).toList();
    final showArms = left.isNotEmpty && right.isNotEmpty;

    Widget armRow(String label, List<Reading> rs) {
      final a = _Averages(rs);
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            Text(
              '${a.systolic}/${a.diastolic} · ${l10n.pulseValue(a.pulse)} '
              '· ${l10n.readingsCount(a.count)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    return Card(
      key: const Key('averagesCard'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.averages,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  l10n.readingsCount(all.count),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Stat(
                  label: l10n.sysShort,
                  value: all.systolic,
                  color: BpColors.systolic,
                ),
                _Stat(
                  label: l10n.diaShort,
                  value: all.diastolic,
                  color: BpColors.diastolic,
                ),
                _Stat(
                  label: l10n.pulseShort,
                  value: all.pulse,
                  color: BpColors.pulse,
                ),
              ],
            ),
            if (showArms) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              armRow(l10n.armLeft, left),
              armRow(l10n.armRight, right),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(label, style: theme.textTheme.labelMedium?.copyWith(color: color)),
        Text(
          '$value',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _ReadingTile extends StatelessWidget {
  const _ReadingTile({required this.reading});

  final Reading reading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = reading;
    final note = r.note;
    return ListTile(
      key: ValueKey('reading-${r.id}'),
      title: Text(
        '${r.systolic}/${r.diastolic} ${l10n.unitMmHg} · '
        '${l10n.pulseValue(r.pulse)}',
      ),
      subtitle: Text(
        '${formatDateTime(context, r.takenAt)} · ${armLabel(l10n, r.arm)}'
        '${note == null ? '' : '\n$note'}',
      ),
      isThreeLine: note != null,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ConfirmScreen.edit(reading: r)),
      ),
    );
  }
}
