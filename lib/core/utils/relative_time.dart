import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';
import '../config/constants.dart';

/// Returns a localized relative time such as "3 min ago".
String formatRelativeTime(
  DateTime time,
  AppLocalizations l10n, {
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(time);
  if (diff.isNegative || diff.inMinutes < 1) {
    return l10n.timeJustNow;
  }
  if (diff.inMinutes < 60) {
    return l10n.timeMinutesAgo(diff.inMinutes);
  }
  if (diff.inHours < 24) {
    return l10n.timeHoursAgo(diff.inHours);
  }
  return l10n.timeDaysAgo(diff.inDays);
}

/// Whether a stock report should be treated as "Unconfirmed".
bool isUnconfirmed(DateTime time, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  return reference.difference(time) > kStockFreshnessThreshold;
}

/// Convenience for widgets that already have a [BuildContext].
String relativeTimeFor(BuildContext context, DateTime time) =>
    formatRelativeTime(time, AppLocalizations.of(context));
