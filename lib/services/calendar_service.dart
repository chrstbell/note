import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/recurrence.dart';
import '../data/models.dart';
import 'auth_service.dart';
import 'notification_service.dart';

class CalendarAuthException implements Exception {
  const CalendarAuthException([
    this.message = 'Google Calendar authorization is missing or expired.',
  ]);
  final String message;
  @override
  String toString() => message;
}

class CalendarApiException implements Exception {
  const CalendarApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;
  @override
  String toString() => 'CalendarApiException($statusCode): $message';
}

/// One-way sync of reminders into the user's primary Google Calendar.
///
/// Events are created, patched and deleted through the Calendar REST API
/// using the OAuth access token managed by [AuthService].
class CalendarService {
  CalendarService({required this.auth, http.Client? client})
    : _client = client ?? http.Client();

  final AuthService auth;
  final http.Client _client;

  static const String _base =
      'https://www.googleapis.com/calendar/v3/calendars/primary/events';

  Future<String> _accessToken({bool interactive = false}) async {
    final token = await auth.calendarAccessToken(interactive: interactive);
    if (token == null || token.isEmpty) throw const CalendarAuthException();
    return token;
  }

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  /// Builds the Google Calendar event resource for [note]'s reminder.
  Map<String, dynamic> buildEvent(NoteModel note) {
    final rec = recurrenceOf(note)!;
    final startLocal = rec.occurrenceAt(0)!;
    final endLocal = startLocal.add(const Duration(minutes: 30));
    final id = isIndonesianLocale;
    final plainLines = note.bodyPlain
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    var summary = note.title.trim();
    if (summary.isEmpty) {
      summary = plainLines.isNotEmpty
          ? plainLines.first
          : (id ? 'Pengingat' : 'Reminder');
    }
    if (summary.length > 120) summary = '${summary.substring(0, 117)}...';
    var description = note.bodyPlain.trim();
    if (description.isEmpty) {
      description = id
          ? 'Pengingat dari aplikasi Note.'
          : 'Reminder from the Note app.';
    }
    if (description.length > 4000) description = description.substring(0, 4000);

    return {
      'summary': summary,
      'description': description,
      'start': {
        'dateTime': startLocal.toUtc().toIso8601String(),
        'timeZone': 'UTC',
      },
      'end': {
        'dateTime': endLocal.toUtc().toIso8601String(),
        'timeZone': 'UTC',
      },
      'recurrence': [rruleFor(rec.unit, rec.interval)],
      'reminders': {'useDefault': true},
      'extendedProperties': {
        'private': {'note_app_note_id': note.id},
      },
    };
  }

  Future<String> createEvent(NoteModel note) async {
    final token = await _accessToken();
    return _create(token, note);
  }

  Future<String> _create(String token, NoteModel note) async {
    final response = await _client.post(
      Uri.parse(_base),
      headers: _headers(token),
      body: jsonEncode(buildEvent(note)),
    );
    final data = _decode(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final eventId = data['id']?.toString();
      if (eventId != null && eventId.isNotEmpty) return eventId;
      throw const CalendarApiException(
        500,
        'Google Calendar returned no event id.',
      );
    }
    throw _exceptionFor(response.statusCode, data);
  }

  /// Updates the event. Returns false when the event no longer exists in
  /// Google Calendar (the caller should create a new one).
  Future<bool> updateEvent(NoteModel note, String eventId) async {
    final token = await _accessToken();
    return _patch(token, note, eventId);
  }

  Future<bool> _patch(String token, NoteModel note, String eventId) async {
    final response = await _client.patch(
      Uri.parse('$_base/${Uri.encodeComponent(eventId)}'),
      headers: _headers(token),
      body: jsonEncode(buildEvent(note)),
    );
    if (response.statusCode == 404 || response.statusCode == 410) return false;
    final data = _decode(response);
    if (response.statusCode == 200) return true;
    throw _exceptionFor(response.statusCode, data);
  }

  /// Deletes the event. Missing events count as success.
  Future<bool> deleteEvent(String eventId) async {
    final token = await _accessToken();
    return _delete(token, eventId);
  }

  Future<bool> _delete(String token, String eventId) async {
    final response = await _client.delete(
      Uri.parse('$_base/${Uri.encodeComponent(eventId)}'),
      headers: _headers(token),
    );
    if (response.statusCode == 200 ||
        response.statusCode == 204 ||
        response.statusCode == 404 ||
        response.statusCode == 410) {
      return true;
    }
    final data = _decode(response);
    throw _exceptionFor(response.statusCode, data);
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.body.isEmpty) return const {};
    try {
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  Exception _exceptionFor(int status, Map<String, dynamic> data) {
    final error = data['error'];
    String message = 'Request failed';
    if (error is Map<String, dynamic>) {
      message = error['message']?.toString() ?? message;
      final errors = error['errors'];
      if (errors is List && errors.isNotEmpty) {
        final reason =
            (errors.first is Map ? (errors.first as Map)['reason'] : null)
                ?.toString();
        if (reason == 'authError' || reason == 'insufficientPermissions') {
          return CalendarAuthException(message);
        }
      }
    }
    if (status == 401) return CalendarAuthException(message);
    if (status == 403 && message.toLowerCase().contains('insufficient')) {
      return CalendarAuthException(message);
    }
    return CalendarApiException(status, message);
  }
}
