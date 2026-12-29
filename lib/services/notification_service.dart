import 'dart:async';
import 'dart:math';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/recurrence.dart';
import '../data/models.dart';

/// Detects the device time zone and prepares the `timezone` package.
Future<void> initTimeZones() async {
  tzdata.initializeTimeZones();
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));
  } catch (_) {
    // Fallback: pick a zone with the same current UTC offset.
    try {
      final offset = DateTime.now().timeZoneOffset;
      for (final location in tz.timeZoneDatabase.locations.values) {
        final now = tz.TZDateTime.now(location);
        if (now.timeZoneOffset == offset) {
          tz.setLocalLocation(location);
          break;
        }
      }
    } catch (_) {
      // Keep the package default (UTC); scheduling still uses absolute instants.
    }
  }
}

/// Schedules local notifications for note reminders.
///
/// Each note gets [slotsPerNote] deterministic notification ids. Slots are
/// re-used for the next upcoming occurrences, and a periodic WorkManager task
/// tops them up while the app is closed.
class NotificationService {
  NotificationService(this._prefs);

  final SharedPreferences _prefs;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? _launchNoteId;

  /// Called with the note id when a reminder notification is tapped.
  void Function(String noteId)? onNotificationTap;

  /// Note id from the notification that cold-started the app, if any.
  String? takePendingLaunchNoteId() {
    final id = _launchNoteId;
    _launchNoteId = null;
    return id;
  }

  static const int slotsPerNote = 8;
  static const String _scheduledNotesKey = 'notif_scheduled_note_ids';
  static const String _channelId = 'note_reminders';
  static const String _channelName = 'Pengingat catatan';
  static const String _channelDescription =
      'Pengingat berulang untuk catatan di Note';

  Future<void> init() async {
    if (_initialized) return;
    // Resource name only: the plugin resolves it with getIdentifier(name,
    // "drawable", package). Kept from shrinking by res/raw/keep.xml.
    const android = AndroidInitializationSettings('ic_stat_note');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          onNotificationTap?.call(payload);
        }
      },
    );
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final payload = launch?.notificationResponse?.payload;
      if ((launch?.didNotificationLaunchApp ?? false) &&
          payload != null &&
          payload.isNotEmpty) {
        _launchNoteId = payload;
      }
    } catch (_) {
      // Launch details are best-effort.
    }
    _initialized = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<bool> requestPermission() async {
    try {
      final granted = await _android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> _canScheduleExact() async {
    try {
      return await _android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Deterministic per-note base id (FNV-1a based, stable across runs).
  static int _baseIdFor(String noteId) {
    var hash = 0x811C9DC5;
    for (final unit in noteId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return (hash & 0x07FFFFFF) * 16;
  }

  static int _idFor(String noteId, int slot) =>
      (_baseIdFor(noteId) + slot) & 0x7FFFFFFF;

  Future<void> _cancelSlots(String noteId) async {
    for (var slot = 0; slot < slotsPerNote; slot++) {
      try {
        await _plugin.cancel(id: _idFor(noteId, slot));
      } catch (_) {
        // Ignore: cancelling an unscheduled id is harmless.
      }
    }
  }

  NotificationDetails _details() => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      styleInformation: BigTextStyleInformation(''),
    ),
  );

  /// Re-schedules every active reminder and cancels slots for reminders that
  /// were turned off or deleted.
  Future<void> rescheduleAll(
    List<NoteModel> notes, {
    DateTime? now,
    String? fallbackTitle,
    String? fallbackBody,
    String? Function(NoteModel note)? titleBuilder,
    String? Function(NoteModel note)? bodyBuilder,
  }) async {
    if (!_initialized) return;
    final current = now ?? DateTime.now();
    final exact = await _canScheduleExact();
    final previousIds =
        _prefs.getStringList(_scheduledNotesKey) ?? const <String>[];
    for (final id in previousIds) {
      await _cancelSlots(id);
    }

    final scheduledIds = <String>[];
    final active = notes.where(
      (n) => isNoteActive(n) && n.reminderEnabled && n.hasReminderSettings,
    );

    for (final note in active) {
      final rec = recurrenceOf(note);
      if (rec == null) continue;
      final occurrences = rec.upcomingAfter(current, slotsPerNote);
      if (occurrences.isEmpty) continue;
      final title = (titleBuilder?.call(note) ?? note.title).trim().isNotEmpty
          ? (titleBuilder?.call(note) ?? note.title).trim()
          : (fallbackTitle ?? 'Pengingat');
      String body;
      if (bodyBuilder != null) {
        body = bodyBuilder(note) ?? '';
      } else {
        final line = note.bodyPlain
            .split('\n')
            .map((l) => l.trim())
            .firstWhere((l) => l.isNotEmpty, orElse: () => '');
        body = line.isNotEmpty
            ? line
            : (fallbackBody ?? 'Waktunya membuka catatanmu.');
      }
      if (body.length > 160) body = '${body.substring(0, 157)}...';
      for (var slot = 0; slot < occurrences.length; slot++) {
        final occ = occurrences[slot];
        final tzDate = tz.TZDateTime(
          tz.local,
          occ.year,
          occ.month,
          occ.day,
          occ.hour,
          occ.minute,
          occ.second,
        );
        final id = _idFor(note.id, slot);
        final payload = note.id;
        try {
          await _plugin.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: tzDate,
            notificationDetails: _details(),
            androidScheduleMode: exact
                ? AndroidScheduleMode.exactAllowWhileIdle
                : AndroidScheduleMode.inexactAllowWhileIdle,
            payload: payload,
          );
        } on PlatformException {
          // Exact alarm permission may have been revoked between check and call.
          try {
            await _plugin.zonedSchedule(
              id: id,
              title: title,
              body: body,
              scheduledDate: tzDate,
              notificationDetails: _details(),
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              payload: payload,
            );
          } catch (_) {
            // Skip this slot.
          }
        } catch (_) {
          // Skip this slot.
        }
      }
      scheduledIds.add(note.id);
    }

    await _prefs.setStringList(_scheduledNotesKey, scheduledIds);
  }

  /// Cancels every reminder slot (used on sign out).
  Future<void> cancelAllScheduled() async {
    final ids = _prefs.getStringList(_scheduledNotesKey) ?? const <String>[];
    for (final id in ids) {
      await _cancelSlots(id);
    }
    await _prefs.setStringList(_scheduledNotesKey, const []);
  }

  Future<void> showTestNotification() async {
    if (!_initialized) return;
    await _plugin.show(
      id: 1,
      title: 'Note',
      body: 'Notifikasi siap dipakai.',
      notificationDetails: _details(),
      payload: '',
    );
  }
}

/// Language used for notification fallback text when no BuildContext exists.
bool get isIndonesianLocale {
  try {
    final locale = PlatformDispatcher.instance.locale;
    return locale.languageCode == 'id';
  } catch (_) {
    return false;
  }
}

String get notifFallbackTitle => isIndonesianLocale ? 'Pengingat' : 'Reminder';
String get notifFallbackBody => isIndonesianLocale
    ? 'Waktunya membuka catatanmu.'
    : 'Time to check your note.';

/// Formats a note's notification title/body using local wording.
String notificationTitleFor(NoteModel note) {
  final title = note.title.trim();
  if (title.isNotEmpty) return title;
  final line = note.bodyPlain
      .split('\n')
      .map((l) => l.trim())
      .firstWhere((l) => l.isNotEmpty, orElse: () => '');
  if (line.isNotEmpty) {
    return line.length > 60 ? '${line.substring(0, 57)}...' : line;
  }
  return notifFallbackTitle;
}

String notificationBodyFor(NoteModel note) {
  final lines = note.bodyPlain
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (note.title.trim().isNotEmpty && lines.isNotEmpty) {
    return lines.first.length > 160
        ? '${lines.first.substring(0, 157)}...'
        : lines.first;
  }
  final minutes = note.reminderInterval ?? 1;
  final unit = ReminderUnit.fromKey(note.reminderUnit);
  if (isIndonesianLocale) {
    final unitLabel = switch (unit) {
      ReminderUnit.day => 'hari',
      ReminderUnit.week => 'minggu',
      ReminderUnit.month => 'bulan',
      ReminderUnit.year => 'tahun',
    };
    return 'Pengingat berulang setiap $minutes $unitLabel.';
  }
  final unitLabel = switch (unit) {
    ReminderUnit.day => 'day',
    ReminderUnit.week => 'week',
    ReminderUnit.month => 'month',
    ReminderUnit.year => 'year',
  };
  return 'Repeating reminder every $minutes $unitLabel${minutes == 1 ? '' : 's'}.';
}

int maxInt(int a, int b) => max(a, b);
