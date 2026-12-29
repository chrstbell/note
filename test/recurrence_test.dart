import 'package:flutter_test/flutter_test.dart';
import 'package:note/core/recurrence.dart';
import 'package:note/data/models.dart';

NoteModel reminderNote({
  required DateTime start,
  String unit = 'month',
  int interval = 1,
  bool enabled = true,
  int? doneUntil,
  int? trashedAt,
}) {
  return NoteModel(
    id: 'n1',
    userId: 'u1',
    createdAt: 0,
    updatedAt: 0,
    reminderEnabled: enabled,
    reminderAt: start.millisecondsSinceEpoch,
    reminderUnit: unit,
    reminderInterval: interval,
    reminderDoneUntil: doneUntil,
    trashedAt: trashedAt,
  );
}

void main() {
  group('Recurrence', () {
    test('monthly series skips months without the start day', () {
      final rec = Recurrence(
        start: DateTime(2026, 1, 31, 9),
        unit: ReminderUnit.month,
        interval: 1,
      );
      expect(rec.occurrenceAt(0), DateTime(2026, 1, 31, 9));
      expect(rec.occurrenceAt(1), isNull); // February has no 31st
      expect(rec.occurrenceAt(2), DateTime(2026, 3, 31, 9));
      expect(rec.occurrenceAt(3), isNull); // April
      expect(rec.occurrenceAt(4), DateTime(2026, 5, 31, 9));
    });

    test('multi-month interval respects the interval', () {
      final rec = Recurrence(
        start: DateTime(2026, 1, 15, 8, 30),
        unit: ReminderUnit.month,
        interval: 3,
      );
      expect(rec.occurrenceAt(1), DateTime(2026, 4, 15, 8, 30));
      expect(rec.occurrenceAt(2), DateTime(2026, 7, 15, 8, 30));
      expect(rec.occurrenceAt(4), DateTime(2027, 1, 15, 8, 30));
    });

    test('yearly series on Feb 29 only occurs on leap years', () {
      final rec = Recurrence(
        start: DateTime(2024, 2, 29, 7),
        unit: ReminderUnit.year,
        interval: 1,
      );
      expect(rec.occurrenceAt(1), isNull); // 2025
      expect(rec.occurrenceAt(2), isNull); // 2026
      expect(rec.occurrenceAt(3), isNull); // 2027
      expect(rec.occurrenceAt(4), DateTime(2028, 2, 29, 7));
    });

    test('daily and weekly arithmetic', () {
      final daily = Recurrence(
        start: DateTime(2026, 12, 30, 10),
        unit: ReminderUnit.day,
        interval: 3,
      );
      expect(daily.occurrenceAt(1), DateTime(2027, 1, 2, 10));
      expect(daily.occurrenceAt(2), DateTime(2027, 1, 5, 10));

      final weekly = Recurrence(
        start: DateTime(2026, 12, 23, 6),
        unit: ReminderUnit.week,
        interval: 2,
      );
      expect(weekly.occurrenceAt(1), DateTime(2027, 1, 6, 6));
    });

    test('latestAtOrBefore returns the newest occurrence not after now', () {
      final rec = Recurrence(
        start: DateTime(2026, 1, 31, 9),
        unit: ReminderUnit.month,
        interval: 1,
      );
      expect(rec.latestAtOrBefore(DateTime(2026, 1, 30)), isNull);
      expect(
        rec.latestAtOrBefore(DateTime(2026, 1, 31, 9)),
        DateTime(2026, 1, 31, 9),
      );
      // February is skipped, so the January occurrence is still the latest.
      expect(
        rec.latestAtOrBefore(DateTime(2026, 2, 28, 23)),
        DateTime(2026, 1, 31, 9),
      );
      expect(
        rec.latestAtOrBefore(DateTime(2026, 3, 31, 9)),
        DateTime(2026, 3, 31, 9),
      );
      expect(
        rec.latestAtOrBefore(DateTime(2026, 4, 30, 23)),
        DateTime(2026, 3, 31, 9),
      );
    });

    test('nextAfter is strictly after the given time', () {
      final rec = Recurrence(
        start: DateTime(2026, 1, 31, 9),
        unit: ReminderUnit.month,
        interval: 1,
      );
      expect(rec.nextAfter(DateTime(2026, 1, 30)), DateTime(2026, 1, 31, 9));
      expect(rec.nextAfter(DateTime(2026, 1, 31, 9)), DateTime(2026, 3, 31, 9));
      expect(rec.nextAfter(DateTime(2026, 2, 10)), DateTime(2026, 3, 31, 9));
    });

    test('upcomingAfter lists the requested number of future occurrences', () {
      final rec = Recurrence(
        start: DateTime(2026, 1, 1, 8),
        unit: ReminderUnit.month,
        interval: 6,
      );
      final upcoming = rec.upcomingAfter(DateTime(2026, 3, 1), 3);
      expect(upcoming, [
        DateTime(2026, 7, 1, 8),
        DateTime(2027, 1, 1, 8),
        DateTime(2027, 7, 1, 8),
      ]);
    });

    test('rruleFor produces Google Calendar RRULE syntax', () {
      expect(rruleFor(ReminderUnit.month, 3), 'RRULE:FREQ=MONTHLY;INTERVAL=3');
      expect(rruleFor(ReminderUnit.day, 0), 'RRULE:FREQ=DAILY;INTERVAL=1');
      expect(rruleFor(ReminderUnit.year, 2), 'RRULE:FREQ=YEARLY;INTERVAL=2');
      expect(rruleFor(ReminderUnit.week, 2), 'RRULE:FREQ=WEEKLY;INTERVAL=2');
    });
  });

  group('Reminder due logic', () {
    test('not due before the first occurrence', () {
      final note = reminderNote(start: DateTime(2026, 12, 31, 9));
      expect(isReminderDue(note, DateTime(2026, 12, 30)), isFalse);
      expect(dueOccurrence(note, DateTime(2026, 12, 30)), isNull);
    });

    test('due at the first occurrence and stays due until acknowledged', () {
      final note = reminderNote(start: DateTime(2026, 12, 1, 9));
      expect(isReminderDue(note, DateTime(2026, 12, 1, 8, 59)), isFalse);
      expect(isReminderDue(note, DateTime(2026, 12, 1, 9)), isTrue);
      expect(
        dueOccurrence(note, DateTime(2026, 12, 5)),
        DateTime(2026, 12, 1, 9),
      );
    });

    test('acknowledging one occurrence clears it and the series continues', () {
      final first = DateTime(2026, 12, 1, 9);
      final note = reminderNote(
        start: first,
        doneUntil: first.millisecondsSinceEpoch,
      );
      expect(isReminderDue(note, DateTime(2026, 12, 20)), isFalse);
      expect(
        nextReminderOccurrence(note, DateTime(2026, 12, 20)),
        DateTime(2027, 1, 1, 9),
      );
      // The next occurrence becomes due on its own.
      expect(isReminderDue(note, DateTime(2027, 1, 1, 9, 1)), isTrue);
      // The latest occurrence is now Feb 1, so that is the pending one.
      expect(
        dueOccurrence(note, DateTime(2027, 2, 15)),
        DateTime(2027, 2, 1, 9),
      );
    });

    test('a later acknowledgment also covers earlier missed occurrences', () {
      final jan = DateTime(2026, 1, 10, 9);
      final apr = DateTime(2026, 4, 10, 9);
      final note = reminderNote(
        start: jan,
        unit: 'month',
        interval: 3,
        doneUntil: apr.millisecondsSinceEpoch,
      );
      expect(isReminderDue(note, DateTime(2026, 6, 1)), isFalse);
      expect(dueOccurrence(note, DateTime(2026, 6, 1)), isNull);
      expect(isReminderDue(note, DateTime(2026, 7, 10, 9)), isTrue);
    });

    test('disabled, trashed and archived notes behave as expected', () {
      final start = DateTime(2026, 1, 1, 9);
      expect(
        isReminderDue(
          reminderNote(start: start, enabled: false),
          DateTime(2026, 2, 1),
        ),
        isFalse,
      );
      expect(
        isReminderDue(
          reminderNote(start: start, trashedAt: 123),
          DateTime(2026, 2, 1),
        ),
        isFalse,
      );
      // Archived notes keep their reminders active.
      final archived = NoteModel(
        id: 'n1',
        userId: 'u1',
        createdAt: 0,
        updatedAt: 0,
        archived: true,
        reminderEnabled: true,
        reminderAt: start.millisecondsSinceEpoch,
        reminderUnit: 'month',
        reminderInterval: 1,
      );
      expect(isReminderDue(archived, DateTime(2026, 2, 1)), isTrue);
    });
  });
}
