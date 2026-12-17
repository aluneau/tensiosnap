import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/reading.dart';
import '../ocr/ocr_types.dart';
import '../state/providers.dart';
import '../state/scanner.dart';
import 'about_screen.dart';
import 'confirm_screen.dart';
import 'format.dart';
import 'results_screen.dart';
import 'scan_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _scanning = false;

  Future<void> _newMeasurement() async {
    final outcome = await Navigator.of(
      context,
    ).push(MaterialPageRoute<ScanOutcome>(builder: (_) => const ScanScreen()));
    if (!mounted) return;
    switch (outcome) {
      case null:
        return;
      case ScanValues(:final result):
        await _confirm(result);
      case ScanTakePhoto():
        await _readPhoto();
    }
  }

  Future<void> _readPhoto() async {
    final picker = ref.read(imagePickerProvider);
    final XFile? photo;
    try {
      photo = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 2000,
        maxHeight: 2000,
      );
    } catch (e) {
      _showError(e);
      return;
    }
    if (photo == null || !mounted) return; // camera cancelled

    setState(() => _scanning = true);
    OcrResult result;
    try {
      result = await ref.read(readingScannerProvider).scan(photo.path);
    } catch (_) {
      result = const OcrResult.empty();
    }
    // Photos are not kept after OCR (fire and forget).
    _deletePhoto(photo.path);
    if (!mounted) return;
    setState(() => _scanning = false);
    await _confirm(result);
  }

  Future<void> _confirm(OcrResult result) async {
    Arm arm;
    try {
      arm = await ref.read(lastArmProvider.future);
    } catch (_) {
      arm = Arm.left;
    }
    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConfirmScreen(ocrResult: result, initialArm: arm),
      ),
    );
  }

  static void _deletePhoto(String path) {
    File(path).delete().then((_) {}, onError: (_) {});
  }

  void _showError(Object e) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.errorGeneric('$e'))));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final latest = ref.watch(latestReadingProvider);
    // Warm up the persisted arm so it is ready for the confirm screen.
    ref.watch(lastArmProvider);

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text(l10n.appTitle),
            actions: [
              IconButton(
                tooltip: l10n.about,
                icon: const Icon(Icons.info_outline),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                latest.when(
                  data: (r) => _LatestReadingCard(reading: r),
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (e, _) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.errorGeneric('$e')),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 72,
                  child: FilledButton.icon(
                    onPressed: _scanning ? null : _newMeasurement,
                    icon: const Icon(Icons.photo_camera, size: 28),
                    label: Text(
                      l10n.newMeasurement,
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: _scanning
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ResultsScreen(),
                            ),
                          ),
                    icon: const Icon(Icons.show_chart),
                    label: Text(l10n.results),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_scanning)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black54,
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(l10n.readingTheDisplay),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LatestReadingCard extends StatelessWidget {
  const _LatestReadingCard({required this.reading});

  final Reading? reading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final r = reading;
    if (r == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                Icons.favorite_border,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.noReadingsYet,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.latestReading, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${r.systolic}/${r.diastolic}',
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Text(l10n.unitMmHg, style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 4),
            Text(l10n.pulseValue(r.pulse), style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '${armLabel(l10n, r.arm)} · ${relativeTime(context, r.takenAt)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
