import '../data/models.dart';

/// Recurrence units, mapped 1:1 to Google Calendar RRULE frequencies.
enum ReminderUnit {
  day('day', 'DAILY'),
  week('week', 'WEEKLY'),
  month('month', 'MONTHLY'),
  year('year', 'YEARLY');

  const ReminderUnit(this.key, this.rruleFreq);

  final String key;
  final String rruleFreq;

  static ReminderUnit fromKey(String? key) {
    for (final unit in values) {
      if (unit.key == key) return unit;
    }
    return ReminderUnit.month;
  }
}

/// A repeating schedule that starts at [start] and repeats every [interval]
/// [unit]s, forever.
///
/// Occurrences are calendar-based in the device's local time. Months and years
/// whose day does not exist are skipped, matching RFC 5545 (RRULE) semantics
/// used by Google Calendar: a monthly reminder starting Jan 31 skips February.
class Recurrence {
  Recurrence({
    required DateTime start,
    required this.unit,
    required int interval,
  }) : start = start.toLocal(),
       interval = interval < 1 ? 1 : interval;

  final DateTime start;
  final ReminderUnit unit;
  final int interval;

  /// The [k]-th occurrence (0-based), or null if that calendar date is skipped.
  DateTime? occurrenceAt(int k) {
    if (k < 0) return null;
    final steps = k * interval;
    switch (unit) {
      case ReminderUnit.day:
        return DateTime(
          start.year,
          start.month,
          start.day + steps,
          start.hour,
          start.minute,
          start.second,
          start.millisecond,
        );
      case ReminderUnit.week:
        return DateTime(
          start.year,
          start.month,
          start.day + steps * 7,
          start.hour,
          start.minute,
          start.second,
          start.millisecond,
        );
      case ReminderUnit.month:
        return _monthOccurrence(steps);
      case ReminderUnit.year:
        return _monthOccurrence(steps * 12);
    }
  }

  DateTime? _monthOccurrence(int addMonths) {
    final zeroBased = (start.month - 1) + addMonths;
    final year = start.year + zeroBased ~/ 12;
    final month = zeroBased % 12 + 1;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    if (start.day > daysInMonth) return null;
    return DateTime(
      year,
      month,
      start.day,
      start.hour,
      start.minute,
      start.second,
      start.millisecond,
    );
  }

  int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  int _estimateK(DateTime localWhen) {
    switch (unit) {
      case ReminderUnit.day:
        return _daysBetween(start, localWhen) ~/ interval;
      case ReminderUnit.week:
        return (_daysBetween(start, localWhen) ~/ 7) ~/ interval;
      case ReminderUnit.month:
      case ReminderUnit.year:
        final months =
            (localWhen.year - start.year) * 12 +
            (localWhen.month - start.month);
        if (months < 0) return -1;
        return months ~/ (unit == ReminderUnit.year ? interval * 12 : interval);
    }
  }

  /// Latest occurrence on or before [when] (local time), or null if the series
  /// has not started yet.
  DateTime? latestAtOrBefore(DateTime when) {
    final localWhen = when.toLocal();
    if (localWhen.isBefore(start)) return null;
    var k = _estimateK(localWhen);
    if (k < 0) k = 0;
    // Walk back until the occurrence is not after `when`.
    var guard = 0;
    while (guard++ < 1000) {
      final occ = occurrenceAt(k);
      if (occ != null && !occ.isAfter(localWhen)) break;
      k--;
      if (k < 0) return null;
    }
    // Walk forward past skipped / invalid slots while still not after `when`.
    guard = 0;
    while (guard++ < 2000) {
      final next = occurrenceAt(k + 1);
      if (next != null && !next.isAfter(localWhen)) {
        k++;
      } else if (next == null) {
        // Skipped calendar date (e.g. Feb 31): peek one step further to know
        // whether the loop should continue.
        final peek = occurrenceAt(k + 2);
        if (peek != null && !peek.isAfter(localWhen)) {
          k += 2;
        } else {
          break;
        }
      } else {
        break;
      }
    }
    return occurrenceAt(k);
  }

  /// First occurrence strictly after [when] (local time).
  DateTime? nextAfter(DateTime when) {
    final localWhen = when.toLocal();
    var k = localWhen.isBefore(start) ? -1 : _estimateK(localWhen);
    if (k < -1) k = -1;
    var guard = 0;
    while (guard++ < 5000) {
      k++;
      final occ = occurrenceAt(k);
      if (occ == null) continue;
      if (occ.isAfter(localWhen)) return occ;
    }
    return null;
  }

  /// The next [count] occurrences strictly after [when].
  List<DateTime> upcomingAfter(DateTime when, int count) {
    final result = <DateTime>[];
    if (count <= 0) return result;
    final localWhen = when.toLocal();
    var k = localWhen.isBefore(start) ? -1 : _estimateK(localWhen);
    if (k < -1) k = -1;
    var guard = 0;
    while (result.length < count && guard++ < 10000) {
      k++;
      final occ = occurrenceAt(k);
      if (occ == null) continue;
      if (occ.isAfter(localWhen)) result.add(occ);
    }
    return result;
  }
}

String rruleFor(ReminderUnit unit, int count) =>
    'RRULE:FREQ=${unit.rruleFreq};INTERVAL=${count < 1 ? 1 : count}';

Recurrence? recurrenceOf(NoteModel note) {
  if (note.reminderAt == null ||
      note.reminderUnit == null ||
      note.reminderInterval == null) {
    return null;
  }
  return Recurrence(
    start: DateTime.fromMillisecondsSinceEpoch(note.reminderAt!),
    unit: ReminderUnit.fromKey(note.reminderUnit),
    interval: note.reminderInterval!,
  );
}

/// Whether [note] is currently active (not deleted and not in Trash).
bool isNoteActive(NoteModel note) => !note.deleted && note.trashedAt == null;

/// A reminder is pending when its latest occurrence is due and hasn't been
/// checked off. A pending reminder stays due until the user marks it done.
bool isReminderDue(NoteModel note, DateTime now) {
  if (!isNoteActive(note) || !note.reminderEnabled) return false;
  final rec = recurrenceOf(note);
  if (rec == null) return false;
  final latest = rec.latestAtOrBefore(now);
  if (latest == null) return false;
  final done = note.reminderDoneUntil;
  return done == null || latest.millisecondsSinceEpoch > done;
}

/// The pending occurrence for a due reminder (local time), or null.
DateTime? dueOccurrence(NoteModel note, DateTime now) {
  if (!isReminderDue(note, now)) return null;
  return recurrenceOf(note)?.latestAtOrBefore(now);
}

/// Next occurrence strictly after [now] (local time).
DateTime? nextReminderOccurrence(NoteModel note, DateTime now) {
  if (!isNoteActive(note) || !note.reminderEnabled) return null;
  return recurrenceOf(note)?.nextAfter(now);
}
