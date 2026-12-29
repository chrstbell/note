import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import 'recurrence.dart';

String intlLocaleCode(Locale locale) =>
    locale.languageCode == 'id' ? 'id_ID' : 'en_US';

/// e.g. "24 Dec" / "24 Des", or with the year when it is not the current year.
String formatShortDate(DateTime date, Locale locale) {
  final local = date.toLocal();
  final now = DateTime.now();
  final pattern = local.year == now.year ? 'd MMM' : 'd MMM yyyy';
  return DateFormat(pattern, intlLocaleCode(locale)).format(local);
}

/// e.g. "Wed, 24 Dec 2026"
String formatFullDate(DateTime date, Locale locale) => DateFormat(
  'EEE, d MMM yyyy',
  intlLocaleCode(locale),
).format(date.toLocal());

/// e.g. "08:30"
String formatTime(DateTime date, Locale locale) =>
    DateFormat('HH:mm', intlLocaleCode(locale)).format(date.toLocal());

/// e.g. "Wed, 24 Dec 2026 · 08:30"
String formatDateTime(DateTime date, Locale locale) => DateFormat(
  'EEE, d MMM yyyy · HH:mm',
  intlLocaleCode(locale),
).format(date.toLocal());

/// Human readable file size, e.g. "64.2 MB" / "64,2 MB".
String formatByteSize(int bytes, Locale locale) {
  if (bytes <= 0) return '';
  const kb = 1024;
  const mb = 1024 * 1024;
  if (bytes >= mb) {
    final value = NumberFormat('#,##0.0', intlLocaleCode(locale));
    return '${value.format(bytes / mb)} MB';
  }
  final value = bytes / kb;
  if (value >= 10) return '${value.round()} KB';
  final short = NumberFormat('#,##0.0', intlLocaleCode(locale));
  return '${short.format(value)} KB';
}

/// "just now", "5 min ago", "3 h ago", otherwise a short date.
String formatRelative(DateTime date, AppLocalizations l, Locale locale) {
  final diff = DateTime.now().difference(date);
  if (diff.isNegative || diff.inSeconds < 45) return l.justNow;
  if (diff.inMinutes < 60) return l.minutesAgo(diff.inMinutes.clamp(1, 59));
  if (diff.inHours < 24) return l.hoursAgo(diff.inHours);
  return formatShortDate(date, locale);
}

String reminderUnitLabel(AppLocalizations l, ReminderUnit unit) {
  switch (unit) {
    case ReminderUnit.day:
      return l.unitDay;
    case ReminderUnit.week:
      return l.unitWeek;
    case ReminderUnit.month:
      return l.unitMonth;
    case ReminderUnit.year:
      return l.unitYear;
  }
}

String scheduleLine(AppLocalizations l, ReminderUnit unit, int interval) =>
    l.reminderScheduleLine(interval, reminderUnitLabel(l, unit));

/// "Every 3 months", "Every 6 months", "Every 10 months", "Every 1 month".
String scheduleLineFull(AppLocalizations l, ReminderUnit unit, int interval) {
  final label = reminderUnitLabel(l, unit);
  final plural = switch (unit) {
    ReminderUnit.day => 'days',
    ReminderUnit.week => 'weeks',
    ReminderUnit.month => 'months',
    ReminderUnit.year => 'years',
  };
  // English needs a plural suffix for intervals other than 1.
  final isEnglish = l.localeName == 'en';
  final unitText = isEnglish && interval != 1 ? plural : label;
  return l.everyInterval(interval, unitText);
}
