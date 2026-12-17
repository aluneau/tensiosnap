import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/reading.dart';

String localeTag(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

String armLabel(AppLocalizations l10n, Arm arm) =>
    arm == Arm.left ? l10n.armLeft : l10n.armRight;

/// e.g. "17 Dec 2026, 08:02" in the current locale.
String formatDateTime(BuildContext context, DateTime dt) =>
    DateFormat.yMMMd(localeTag(context)).add_Hm().format(dt);

/// "Just now", "5 minutes ago", "Yesterday"… falling back to a date after a
/// week.
String relativeTime(BuildContext context, DateTime dt, {DateTime? now}) {
  final l10n = AppLocalizations.of(context)!;
  final diff = (now ?? DateTime.now()).difference(dt);
  if (diff.inMinutes < 1) return l10n.justNow;
  if (diff.inHours < 1) return l10n.minutesAgo(diff.inMinutes);
  if (diff.inDays < 1) return l10n.hoursAgo(diff.inHours);
  if (diff.inDays <= 7) return l10n.daysAgo(diff.inDays);
  return formatDateTime(context, dt);
}
