import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'data/app_controller.dart';
import 'data/database.dart';
import 'services/auth_service.dart';
import 'services/background.dart';
import 'services/calendar_service.dart';
import 'services/notification_service.dart';
import 'services/sync_service.dart';
import 'services/update_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Locale data for date formatting and time zones for exact reminders.
  await initializeDateFormatting();
  await initTimeZones();

  final prefs = await SharedPreferences.getInstance();

  if (AppConfig.hasSupabase) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
    } catch (e) {
      debugPrint('Supabase init failed: $e');
    }
  }

  final auth = AuthService();
  if (AppConfig.hasGoogle) {
    await auth.initGoogle();
  }

  final db = await AppDatabase.open();
  final notifications = NotificationService(prefs);
  final calendar = AppConfig.hasGoogle ? CalendarService(auth: auth) : null;

  final controller = AppController(
    db: db,
    auth: auth,
    notifications: notifications,
    prefs: prefs,
    calendar: calendar,
    sync: _buildSync(db),
    updates: UpdateService(),
  );

  runApp(NoteApp(controller: controller));
  unawaited(controller.init());
  unawaited(_registerBackgroundTask());
}

SyncService? _buildSync(AppDatabase db) {
  if (!AppConfig.hasSupabase) return null;
  try {
    return SyncService(db: db, client: Supabase.instance.client);
  } catch (_) {
    return null;
  }
}

Future<void> _registerBackgroundTask() async {
  try {
    await registerReminderTopUp();
  } catch (e) {
    debugPrint('Background task registration failed: $e');
  }
}
