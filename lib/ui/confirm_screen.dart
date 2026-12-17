import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/reading.dart';
import '../ocr/ocr_types.dart';
import '../scan/scan_log.dart';
import '../state/providers.dart';
import '../state/reading_validation.dart';
import 'format.dart';

/// Confirms a new reading coming from OCR ([ocrResult]) or edits an existing
/// one ([reading]). Pops `true` after a save or delete.
class ConfirmScreen extends ConsumerStatefulWidget {
  const ConfirmScreen({
    super.key,
    required OcrResult this.ocrResult,
    this.initialArm,
  }) : reading = null;

  const ConfirmScreen.edit({super.key, required Reading this.reading})
    : ocrResult = null,
      initialArm = null;

  final OcrResult? ocrResult;
  final Reading? reading;

  /// Arm preselected for a new reading; falls back to the last used arm.
  final Arm? initialArm;

  bool get isEdit => reading != null;

  @override
  ConsumerState<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends ConsumerState<ConfirmScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _sys;
  late final TextEditingController _dia;
  late final TextEditingController _pulse;
  late final TextEditingController _note;
  late Arm _arm;
  late DateTime _takenAt;
  bool _saving = false;
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    final r = widget.reading;
    final ocr = widget.ocrResult;
    _sys = TextEditingController(text: '${r?.systolic ?? ocr?.systolic ?? ''}');
    _dia = TextEditingController(
      text: '${r?.diastolic ?? ocr?.diastolic ?? ''}',
    );
    _pulse = TextEditingController(text: '${r?.pulse ?? ocr?.pulse ?? ''}');
    _note = TextEditingController(text: r?.note ?? '');
    for (final c in [_sys, _dia, _pulse]) {
      c.addListener(_onChanged);
    }
    _arm =
        r?.arm ??
        widget.initialArm ??
        ref.read(lastArmProvider).value ??
        Arm.left;
    final now = DateTime.now();
    _takenAt =
        r?.takenAt ??
        DateTime(now.year, now.month, now.day, now.hour, now.minute);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    for (final c in [_sys, _dia, _pulse, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _message(AppLocalizations l10n, ValueError? e, ValueRange range) =>
      switch (e) {
        null => null,
        ValueError.required => l10n.errorRequired,
        ValueError.outOfRange => l10n.errorRange(range.min, range.max),
        ValueError.systolicNotAboveDiastolic => l10n.errorSysNotAboveDia,
      };

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _takenAt.isAfter(now) ? now : _takenAt,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date == null) return;
    setState(() {
      _takenAt = DateTime(
        date.year,
        date.month,
        date.day,
        _takenAt.hour,
        _takenAt.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_takenAt),
    );
    if (time == null) return;
    setState(() {
      _takenAt = DateTime(
        _takenAt.year,
        _takenAt.month,
        _takenAt.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final note = _note.text.trim();
    final reading = Reading(
      id: widget.reading?.id,
      takenAt: _takenAt,
      systolic: int.parse(_sys.text.trim()),
      diastolic: int.parse(_dia.text.trim()),
      pulse: int.parse(_pulse.text.trim()),
      arm: _arm,
      note: note.isEmpty ? null : note,
    );
    setState(() => _saving = true);
    try {
      final repo = await ref.read(readingRepositoryProvider.future);
      if (widget.isEdit) {
        await repo.update(reading);
      } else {
        await repo.insert(reading);
        ScanLog.add({
          'saved': [reading.systolic, reading.diastolic, reading.pulse],
        });
        await ScanLog.close();
        await ref.read(lastArmProvider.notifier).set(reading.arm);
      }
      ref.read(readingsVersionProvider.notifier).bump();
      messenger.showSnackBar(SnackBar(content: Text(l10n.readingSaved)));
      navigator.pop(true);
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric('$e'))));
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteConfirmTitle),
        content: Text(l10n.deleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final repo = await ref.read(readingRepositoryProvider.future);
      await repo.delete(widget.reading!.id!);
      ref.read(readingsVersionProvider.notifier).bump();
      messenger.showSnackBar(SnackBar(content: Text(l10n.readingDeleted)));
      navigator.pop(true);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric('$e'))));
    }
  }

  Widget _numberField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String unit,
    required String? Function(String?) validator,
    TextInputAction action = TextInputAction.next,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final highlight = !widget.isEdit && controller.text.trim().isEmpty;
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: TextInputType.number,
      textInputAction: action,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(3),
      ],
      style: Theme.of(context).textTheme.headlineSmall,
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        border: const OutlineInputBorder(),
        filled: highlight,
        fillColor: highlight
            ? scheme.errorContainer.withValues(alpha: 0.5)
            : null,
        enabledBorder: highlight
            ? OutlineInputBorder(
                borderSide: BorderSide(color: scheme.error, width: 2),
              )
            : null,
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = localeTag(context);
    final confidence = widget.ocrResult?.confidence;
    final banner = switch (confidence) {
      OcrConfidence.partial => l10n.ocrPartial,
      OcrConfidence.none => l10n.ocrNone,
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEdit ? l10n.editReadingTitle : l10n.newReadingTitle,
        ),
        actions: [
          if (widget.isEdit)
            IconButton(
              key: const Key('delete'),
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidate,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (banner != null) ...[
                Card(
                  key: const Key('ocrBanner'),
                  color: theme.colorScheme.tertiaryContainer,
                  child: ListTile(
                    leading: Icon(
                      Icons.warning_amber_rounded,
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                    title: Text(
                      banner,
                      style: TextStyle(
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _numberField(
                key: const Key('sysField'),
                controller: _sys,
                label: l10n.systolic,
                unit: l10n.unitMmHg,
                validator: (v) => _message(
                  l10n,
                  validateSystolic(v, _dia.text),
                  systolicRange,
                ),
              ),
              const SizedBox(height: 12),
              _numberField(
                key: const Key('diaField'),
                controller: _dia,
                label: l10n.diastolic,
                unit: l10n.unitMmHg,
                validator: (v) => _message(
                  l10n,
                  validateValue(v, diastolicRange),
                  diastolicRange,
                ),
              ),
              const SizedBox(height: 12),
              _numberField(
                key: const Key('pulseField'),
                controller: _pulse,
                label: l10n.pulse,
                unit: l10n.unitPerMin,
                action: TextInputAction.done,
                validator: (v) =>
                    _message(l10n, validateValue(v, pulseRange), pulseRange),
              ),
              const SizedBox(height: 20),
              Text(l10n.arm, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<Arm>(
                segments: [
                  ButtonSegment(value: Arm.left, label: Text(l10n.left)),
                  ButtonSegment(value: Arm.right, label: Text(l10n.right)),
                ],
                selected: {_arm},
                onSelectionChanged: (s) => setState(() => _arm = s.first),
              ),
              const SizedBox(height: 20),
              Text(l10n.dateTime, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('dateButton'),
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today),
                      label: Text(DateFormat.yMMMd(locale).format(_takenAt)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('timeButton'),
                      onPressed: _pickTime,
                      icon: const Icon(Icons.schedule),
                      label: Text(DateFormat.Hm(locale).format(_takenAt)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                key: const Key('noteField'),
                controller: _note,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.note,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  key: const Key('saveButton'),
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(l10n.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
