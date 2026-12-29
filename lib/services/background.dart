import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../data/database.dart';
import '../data/models.dart';
import 'notification_service.dart';

/// Periodic background task that tops up the rolling window of scheduled
/// reminder notifications while the app stays closed.
const String reminderTopUpTask = 'note-reminder-top-up';

@pragma('vm:entry-point')
void reminderCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      DartPluginRegistrant.ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('last_user_id');
      if (userId == null) return true;
      await initTimeZones();
      // Use a dedicated connection: the UI isolate may have the shared
      // sqflite instance open, and closing it here must not close that one.
      final db = await AppDatabase.open(singleInstance: false);
      try {
        final rows = await db.rowsForUser('notes', userId);
        final notes = rows.map(NoteModel.fromDb).toList();
        final notifications = NotificationService(prefs);
        await notifications.init();
        await notifications.rescheduleAll(
          notes,
          titleBuilder: notificationTitleFor,
          bodyBuilder: notificationBodyFor,
        );
      } finally {
        await db.close();
      }
      return true;
    } catch (e) {
      debugPrint('Reminder top-up failed: $e');
      return true;
    }
  });
}

/// Registers the periodic reminder top-up task. Safe to call on every launch.
Future<void> registerReminderTopUp() async {
  await Workmanager().initialize(reminderCallbackDispatcher);
  await Workmanager().registerPeriodicTask(
    reminderTopUpTask,
    reminderTopUpTask,
    frequency: const Duration(hours: 12),
    constraints: Constraints(networkType: NetworkType.notRequired),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}
