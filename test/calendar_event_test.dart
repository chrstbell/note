import 'package:flutter_test/flutter_test.dart';
import 'package:note/data/models.dart';
import 'package:note/services/auth_service.dart';
import 'package:note/services/calendar_service.dart';

NoteModel note({
  String title = 'Dentist',
  String plain = 'Bring the insurance card',
  DateTime? start,
  String unit = 'month',
  int interval = 3,
}) {
  final when = start ?? DateTime(2026, 12, 24, 8, 30);
  return NoteModel(
    id: 'note-123',
    userId: 'user-1',
    title: title,
    bodyPlain: plain,
    createdAt: 0,
    updatedAt: 0,
    reminderEnabled: true,
    reminderAt: when.millisecondsSinceEpoch,
    reminderUnit: unit,
    reminderInterval: interval,
  );
}

void main() {
  test('buildEvent creates a 30 minute recurring UTC event', () {
    final service = CalendarService(auth: AuthService());
    final start = DateTime(2026, 12, 24, 8, 30);
    final event = service.buildEvent(note(start: start));

    // Timed in UTC, 30 minutes long.
    expect(event['start']['timeZone'], 'UTC');
    expect(event['end']['timeZone'], 'UTC');
    final startUtc = DateTime.parse(event['start']['dateTime'] as String);
    final endUtc = DateTime.parse(event['end']['dateTime'] as String);
    expect(startUtc.isUtc, isTrue);
    expect(startUtc, start.toUtc());
    expect(endUtc.difference(startUtc), const Duration(minutes: 30));

    // One-way link + recurring schedule.
    expect(event['recurrence'], ['RRULE:FREQ=MONTHLY;INTERVAL=3']);
    expect(
      event['extendedProperties']['private']['note_app_note_id'],
      'note-123',
    );
    expect(event['summary'], 'Dentist');
    expect(event['description'], 'Bring the insurance card');
  });

  test('buildEvent falls back to note body when the title is empty', () {
    final service = CalendarService(auth: AuthService());
    final event = service.buildEvent(
      note(title: '   ', plain: 'First line\nSecond line'),
    );
    expect(event['summary'], 'First line');
    expect(event['description'], 'First line\nSecond line');
  });

  test('buildEvent uses DAILY / WEEKLY / YEARLY frequencies', () {
    final service = CalendarService(auth: AuthService());
    expect(service.buildEvent(note(unit: 'day', interval: 2))['recurrence'], [
      'RRULE:FREQ=DAILY;INTERVAL=2',
    ]);
    expect(service.buildEvent(note(unit: 'week', interval: 1))['recurrence'], [
      'RRULE:FREQ=WEEKLY;INTERVAL=1',
    ]);
    expect(service.buildEvent(note(unit: 'year', interval: 1))['recurrence'], [
      'RRULE:FREQ=YEARLY;INTERVAL=1',
    ]);
  });
}
