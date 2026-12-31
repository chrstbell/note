import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/config.dart';
import '../core/recurrence.dart';
import '../services/auth_service.dart';
import '../services/calendar_service.dart';
import '../services/home_widget_service.dart';
import '../services/notification_service.dart';
import '../services/sync_service.dart';
import '../services/update_service.dart';
import 'database.dart';
import 'models.dart';

const _uuid = Uuid();

/// Single source of truth for auth, local data, sync, reminders and settings.
class AppController extends ChangeNotifier {
  AppController({
    required this.db,
    required this.auth,
    required this.notifications,
    required this.prefs,
    this.calendar,
    this.sync,
    this.updates,
    this.updateInstaller = const UpdateInstaller(),
    this.listenConnectivity = true,
  });

  final AppDatabase db;
  final AuthService auth;
  final NotificationService notifications;
  final SharedPreferences prefs;
  final CalendarService? calendar;
  final SyncService? sync;
  final UpdateService? updates;
  final UpdateInstaller updateInstaller;
  final bool listenConnectivity;

  // --- Auth / lifecycle state -------------------------------------------------
  AppUser? user;
  bool initializing = true;
  bool signingIn = false;
  bool authError = false;
  String? pendingOpenNoteId;
  bool pendingCreateNote = false;
  bool pendingGoHome = false;
  String? pendingOpenFolderId;

  // --- Connectivity / sync state ---------------------------------------------
  bool online = true;
  bool syncing = false;
  bool lastSyncFailed = false;
  DateTime? lastSyncedAt;
  int pendingChanges = 0;
  bool _syncAgain = false;

  /// Automatic background sync runs at most once every few hours instead of
  /// after every edit; manual [syncNow] calls always run immediately.
  static const Duration autoSyncInterval = Duration(hours: 3);
  DateTime? _lastSyncAttemptAt;

  // --- Calendar state ----------------------------------------------------------
  bool calendarEnabled = false;
  bool calendarNeedsAuth = false;
  bool calendarBusy = false;
  int pendingCalendar = 0;
  bool _calendarAgain = false;
  bool _calendarDisableInProgress = false;
  Future<void>? _calendarRun;

  // --- Preferences -------------------------------------------------------------
  ThemeMode themeMode = ThemeMode.system;
  String appVersion = '';

  // --- App updates -------------------------------------------------------------
  static const String updateErrorCheck = 'check';
  static const String updateErrorDownload = 'download';
  static const String updateErrorInstall = 'install';
  static const Duration _updateCheckInterval = Duration(hours: 6);
  static const String _updateDismissedKey = 'update_dismissed_version';
  UpdateInfo? updateInfo;
  bool updateChecking = false;
  bool updateCheckFailed = false;
  bool updateUpToDate = false;
  bool updateDownloading = false;
  bool updateDismissed = false;
  bool updateWaitingPermission = false;
  String? updateReadyPath;
  String? updateError;
  int updateReceivedBytes = 0;
  int? updateTotalBytes;
  DateTime? _lastUpdateCheck;
  int _lastUpdatePercent = -1;

  // --- Data --------------------------------------------------------------------
  List<FolderModel> folders = const [];
  List<NoteModel> notes = const [];
  List<ChecklistItemModel> checklistItems = const [];
  List<NoteImageModel> images = const [];
  List<LabelModel> labels = const [];
  List<NoteLabelModel> noteLabels = const [];

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _syncTimer;
  Future<void> _notifQueue = Future.value();
  String? _lastReminderFingerprint;
  final Set<String> _downloadingImages = <String>{};
  bool _disposed = false;

  // ---------------------------------------------------------------------------
  // Init / auth
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    // Connect the Android home-screen widgets before any data loads so an
    // action that launched the app from a widget is received and queued.
    HomeWidgetService.attach(this);
    themeMode = _themeModeFromName(prefs.getString('theme_mode'));
    try {
      final info = await PackageInfo.fromPlatform();
      appVersion = info.version == ''
          ? info.buildNumber
          : '${info.version} (${info.buildNumber})';
    } catch (_) {
      appVersion = '';
    }

    try {
      final results = await Connectivity().checkConnectivity();
      online = !results.contains(ConnectivityResult.none);
    } catch (_) {
      online = true;
    }
    if (listenConnectivity) {
      try {
        _connectivitySub = Connectivity().onConnectivityChanged.listen((
          results,
        ) {
          final wasOnline = online;
          online = !results.contains(ConnectivityResult.none);
          _notify();
          if (online && !wasOnline && user != null) {
            _maybeAutoSync();
          }
        });
      } catch (_) {
        // Connectivity events are a nice-to-have; manual sync still works.
      }
    }

    try {
      await notifications.init();
    } catch (e) {
      debugPrint('Notifications init failed: $e');
    }
    notifications.onNotificationTap = (noteId) {
      pendingOpenNoteId = noteId;
      _notify();
    };
    final launchNoteId = notifications.takePendingLaunchNoteId();
    if (launchNoteId != null) pendingOpenNoteId = launchNoteId;

    AppUser? restored;
    if (AppConfig.isConfigured) {
      try {
        restored = await auth.restoreSession();
      } catch (_) {
        restored = null;
      }
    }
    if (restored != null) {
      try {
        await _enterUser(restored, triggerSync: true);
      } catch (e) {
        // Never leave the app on the splash screen if startup fails.
        debugPrint('Session restore failed: $e');
      }
    }
    initializing = false;
    _notify();
    // Look for a newer release in the background; failures stay silent here
    // and are only surfaced when the user checks manually from Settings.
    if (updates != null) unawaited(checkForUpdates());
  }

  Future<void> signIn() async {
    if (signingIn) return;
    signingIn = true;
    authError = false;
    _notify();
    try {
      final signedIn = await auth.signInWithGoogle();
      await _enterUser(signedIn, triggerSync: true);
    } on SignInCancelled {
      // User closed the account picker on purpose; no error message needed.
    } catch (e) {
      debugPrint('Sign in failed: $e');
      authError = true;
    } finally {
      signingIn = false;
      _notify();
    }
  }

  Future<void> signOut() async {
    _syncTimer?.cancel();
    _syncTimer = null;
    _lastSyncAttemptAt = null;
    await notifications.cancelAllScheduled();
    try {
      await auth.signOut();
    } catch (_) {
      // Continue with local sign-out regardless.
    }
    user = null;
    folders = const [];
    notes = const [];
    checklistItems = const [];
    images = const [];
    labels = const [];
    noteLabels = const [];
    calendarEnabled = false;
    calendarNeedsAuth = false;
    pendingCalendar = 0;
    pendingChanges = 0;
    lastSyncedAt = null;
    lastSyncFailed = false;
    pendingOpenNoteId = null;
    pendingCreateNote = false;
    pendingGoHome = false;
    pendingOpenFolderId = null;
    _lastReminderFingerprint = null;
    _notify();
  }

  Future<void> _enterUser(AppUser signedIn, {bool triggerSync = false}) async {
    user = signedIn;
    await prefs.setString('last_user_id', signedIn.id);
    calendarEnabled = prefs.getBool(_calendarEnabledKey(signedIn.id)) ?? false;
    calendarNeedsAuth = false;
    final lastSync = prefs.getInt(_lastSyncKey(signedIn.id));
    lastSyncedAt = lastSync == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(lastSync);
    _lastSyncAttemptAt = lastSyncedAt;
    lastSyncFailed = false;
    await reload();
    _notify();
    if (calendarEnabled) {
      unawaited(_reconcileCalendar());
    }
    if (triggerSync) {
      _maybeAutoSync();
    }
  }

  // ---------------------------------------------------------------------------
  // Sync
  // ---------------------------------------------------------------------------

  Future<bool> syncNow() async {
    final currentUser = user;
    final syncService = sync;
    if (currentUser == null || syncService == null) return false;
    if (syncing) {
      _syncAgain = true;
      return true;
    }
    if (!online) {
      lastSyncFailed = true;
      _notify();
      return false;
    }
    _syncTimer?.cancel();
    _syncTimer = null;
    _lastSyncAttemptAt = DateTime.now();
    syncing = true;
    lastSyncFailed = false;
    _notify();
    var ok = false;
    try {
      await syncService.sync(currentUser.id);
      ok = true;
      lastSyncedAt = DateTime.now();
      await prefs.setInt(
        _lastSyncKey(currentUser.id),
        lastSyncedAt!.millisecondsSinceEpoch,
      );
      if (user?.id != currentUser.id) return true;
      await reload();
      if (calendarEnabled) {
        if (auth.googleAccount == null) {
          await auth.tryRestoreGoogle();
        }
        unawaited(_reconcileCalendar());
      }
    } catch (e) {
      debugPrint('Sync failed: $e');
      ok = false;
    }
    syncing = false;
    lastSyncFailed = !ok;
    if (user?.id == currentUser.id) {
      await _refreshCounters();
      _notify();
      if (_syncAgain) {
        _syncAgain = false;
        unawaited(syncNow());
      }
    }
    return ok;
  }

  /// Schedules the next background sync without resetting the throttle on
  /// every edit: a single timer targets the remaining part of
  /// [autoSyncInterval] (or a short 3 second debounce when the interval has
  /// already elapsed).
  void _scheduleSync() {
    if (sync == null || user == null) return;
    final existing = _syncTimer;
    if (existing != null && existing.isActive) return;
    var delay = const Duration(seconds: 3);
    final last = _lastSyncAttemptAt;
    if (last != null) {
      final remaining = autoSyncInterval - DateTime.now().difference(last);
      if (remaining > delay) delay = remaining;
    }
    _syncTimer = Timer(delay, () {
      _syncTimer = null;
      if (user == null || sync == null || !online) return;
      unawaited(syncNow());
    });
  }

  /// Syncs automatically only when [autoSyncInterval] has passed since the
  /// last attempt; otherwise it keeps a timer for the remaining time.
  void _maybeAutoSync() {
    if (sync == null || user == null) return;
    final last = _lastSyncAttemptAt;
    if (last != null && DateTime.now().difference(last) < autoSyncInterval) {
      _scheduleSync();
      return;
    }
    if (!online || syncing) return;
    unawaited(syncNow());
  }

  /// Called when the app returns to the foreground.
  void onAppResumed() {
    _onUpdateAppResumed();
    if (user == null) return;
    // Checklist rows on the home-screen widgets update the local database
    // directly while the app is in the background; reload when that happened
    // so the UI matches and the change is queued for sync.
    unawaited(_refreshAfterWidgetEdits());
    if (online) _maybeAutoSync();
  }

  Future<void> _refreshAfterWidgetEdits() async {
    if (user == null) return;
    final changed = await HomeWidgetService.consumeLocalEdits();
    if (!changed || user == null) return;
    await reload();
    _scheduleSync();
  }

  // ---------------------------------------------------------------------------
  // In-app updates
  // ---------------------------------------------------------------------------

  /// Whether the Home banner should announce [updateInfo].
  bool get updateBannerVisible => updateInfo != null && !updateDismissed;

  /// Download progress between 0 and 1, or `null` when the total is unknown.
  double? get updateProgress {
    final total = updateTotalBytes;
    if (total == null || total <= 0) return null;
    return (updateReceivedBytes / total).clamp(0.0, 1.0);
  }

  /// Checks GitHub Releases for a newer version.
  ///
  /// Called automatically on launch and at most every few hours when the app
  /// returns to the foreground; [manual] checks report failures to the UI.
  Future<UpdateCheckOutcome> checkForUpdates({bool manual = false}) async {
    final service = updates;
    if (service == null) return UpdateCheckOutcome.skipped;
    if (updateChecking || updateDownloading) {
      return UpdateCheckOutcome.skipped;
    }
    if (!manual && !online) return UpdateCheckOutcome.skipped;
    updateChecking = true;
    if (manual) updateError = null;
    _notify();

    UpdateInfo? info;
    var failed = false;
    try {
      info = await service.checkForUpdate();
      updateCheckFailed = false;
    } catch (e) {
      debugPrint('Update check failed: $e');
      updateCheckFailed = true;
      failed = true;
    }
    updateChecking = false;
    _lastUpdateCheck = DateTime.now();
    if (failed) {
      if (manual) updateError = updateErrorCheck;
      _notify();
      return UpdateCheckOutcome.failed;
    }

    if (info == null) {
      final hadUpdate = updateInfo != null;
      updateUpToDate = true;
      updateInfo = null;
      updateDismissed = false;
      updateReadyPath = null;
      updateWaitingPermission = false;
      updateError = null;
      updateReceivedBytes = 0;
      updateTotalBytes = null;
      _notify();
      if (hadUpdate) unawaited(_cleanOldDownloads());
      return UpdateCheckOutcome.upToDate;
    }

    updateError = null;
    updateUpToDate = false;
    final sameRelease = updateInfo?.tagName == info.tagName;
    updateInfo = info;
    if (!sameRelease) {
      updateWaitingPermission = false;
      updateReadyPath = null;
      updateReceivedBytes = 0;
      updateTotalBytes = info.sizeBytes > 0 ? info.sizeBytes : null;
      updateDismissed = prefs.getString(_updateDismissedKey) == info.tagName;
      await _findDownloadedUpdate(info);
    }
    _notify();
    return UpdateCheckOutcome.available;
  }

  /// Hides the Home banner for the current release (it stays available in
  /// Settings).
  Future<void> dismissUpdateBanner() async {
    final info = updateInfo;
    if (info == null) return;
    updateDismissed = true;
    _notify();
    await prefs.setString(_updateDismissedKey, info.tagName);
  }

  /// Downloads the release APK straight into the app's private folder.
  Future<void> downloadUpdate() async {
    final service = updates;
    final info = updateInfo;
    if (service == null || info == null || updateDownloading) return;
    if (!online) {
      updateError = updateErrorDownload;
      _notify();
      return;
    }
    updateDownloading = true;
    updateError = null;
    updateReceivedBytes = 0;
    updateTotalBytes = info.sizeBytes > 0 ? info.sizeBytes : null;
    _lastUpdatePercent = -1;
    _notify();
    try {
      final dirPath = await updateInstaller.updatesDirectory();
      if (dirPath == null) {
        throw const UpdateException('updates folder unavailable');
      }
      final file = await service.downloadApk(
        info,
        directory: Directory(dirPath),
        onProgress: _onUpdateProgress,
      );
      updateReadyPath = file.path;
      try {
        updateReceivedBytes = await file.length();
      } catch (_) {}
      updateTotalBytes = info.sizeBytes > 0
          ? info.sizeBytes
          : updateReceivedBytes;
      unawaited(_cleanOldDownloads(keepPath: file.path));
    } on UpdateCancelled {
      // Cancelled downloads simply return to the "Download update" button.
    } catch (e) {
      debugPrint('Update download failed: $e');
      updateError = updateErrorDownload;
    }
    updateDownloading = false;
    _notify();
  }

  void _onUpdateProgress(int received, int? total) {
    updateReceivedBytes = received;
    if (total != null && total > 0) updateTotalBytes = total;
    final progress = updateProgress;
    final percent = progress == null ? -1 : (progress * 100).floor();
    if (percent != _lastUpdatePercent) {
      _lastUpdatePercent = percent;
      _notify();
    }
  }

  /// Hands the downloaded APK to Android's package installer.
  ///
  /// When Note is not yet allowed to install unknown apps, the system
  /// settings screen is opened instead; [onAppResumed] finishes the install
  /// as soon as the permission has been granted.
  Future<void> installUpdate() async {
    final path = updateReadyPath;
    if (path == null || updateDownloading) return;
    updateError = null;
    try {
      if (!await File(path).exists()) {
        updateReadyPath = null;
        updateError = updateErrorDownload;
        _notify();
        return;
      }
      final allowed = await updateInstaller.canRequestPackageInstalls();
      if (!allowed) {
        updateWaitingPermission = true;
        final opened = await updateInstaller.openInstallPermissionSettings();
        if (!opened) {
          updateWaitingPermission = false;
          updateError = updateErrorInstall;
        }
        _notify();
        return;
      }
      await _launchInstaller(path);
    } catch (e) {
      debugPrint('Update install failed: $e');
      updateError = updateErrorInstall;
      _notify();
    }
  }

  void _onUpdateAppResumed() {
    if (updates == null) return;
    if (updateWaitingPermission && updateReadyPath != null) {
      unawaited(_continueInstallAfterPermission());
      return;
    }
    final last = _lastUpdateCheck;
    if (last == null ||
        DateTime.now().difference(last) > _updateCheckInterval) {
      unawaited(checkForUpdates());
    }
  }

  Future<void> _continueInstallAfterPermission() async {
    final path = updateReadyPath;
    if (path == null) {
      updateWaitingPermission = false;
      return;
    }
    var allowed = false;
    try {
      allowed = await updateInstaller.canRequestPackageInstalls();
    } catch (_) {}
    // Still not allowed: keep the hint so the user can open Settings again.
    if (!allowed) return;
    updateWaitingPermission = false;
    if (!await File(path).exists()) {
      updateReadyPath = null;
      updateError = updateErrorDownload;
      _notify();
      return;
    }
    await _launchInstaller(path);
  }

  Future<void> _launchInstaller(String path) async {
    final result = await updateInstaller.installApk(path);
    switch (result) {
      case 'ok':
        updateWaitingPermission = false;
      case 'permission':
        updateWaitingPermission = true;
        await updateInstaller.openInstallPermissionSettings();
      case 'missing':
        updateReadyPath = null;
        updateWaitingPermission = false;
        updateError = updateErrorDownload;
      default:
        updateWaitingPermission = false;
        updateError = updateErrorInstall;
    }
    _notify();
  }

  Future<void> _findDownloadedUpdate(UpdateInfo info) async {
    final dirPath = await updateInstaller.updatesDirectory();
    if (dirPath == null) return;
    try {
      final file = File(p.join(dirPath, info.fileName));
      if (!await file.exists()) return;
      final length = await file.length();
      if (length < 1024) return;
      if (info.sizeBytes > 0 && length != info.sizeBytes) return;
      updateReadyPath = file.path;
      updateReceivedBytes = length;
      updateTotalBytes = info.sizeBytes > 0 ? info.sizeBytes : length;
    } catch (_) {}
  }

  Future<void> _cleanOldDownloads({String? keepPath}) async {
    final service = updates;
    if (service == null) return;
    final dirPath = await updateInstaller.updatesDirectory();
    if (dirPath == null) return;
    await service.cleanDownloads(Directory(dirPath), keepPath: keepPath);
  }

  // ---------------------------------------------------------------------------
  // Calendar
  // ---------------------------------------------------------------------------

  Future<bool> connectCalendar() async {
    final currentUser = user;
    final calendarService = calendar;
    if (currentUser == null || calendarService == null) return false;
    final granted = await auth.authorizeCalendar();
    if (!granted) {
      calendarNeedsAuth = true;
      _notify();
      return false;
    }
    await prefs.setBool(_calendarEnabledKey(currentUser.id), true);
    calendarEnabled = true;
    calendarNeedsAuth = false;
    await db.markGoogleDirtyForAll(currentUser.id);
    await reload();
    _notify();
    unawaited(_reconcileCalendar());
    return true;
  }

  Future<bool> disableCalendar() async {
    final currentUser = user;
    final calendarService = calendar;
    if (currentUser == null || calendarService == null) return false;
    final inFlight = _calendarRun;
    if (inFlight != null) {
      await inFlight;
    }
    _calendarDisableInProgress = true;
    try {
      final rows = await db.db.query(
        'notes',
        columns: ['id', 'google_event_id'],
        where: 'user_id = ? AND google_event_id IS NOT NULL',
        whereArgs: [currentUser.id],
      );
      if (rows.isNotEmpty) {
        final token = await auth.calendarAccessToken(interactive: true);
        if (token == null) {
          calendarNeedsAuth = true;
          _notify();
          return false;
        }
        final cleared = <String>[];
        for (final row in rows) {
          final noteId = row['id'] as String;
          final eventId = row['google_event_id'] as String;
          try {
            await calendarService.deleteEvent(eventId);
            await db.updateNoteGoogle(noteId, null, googleDirty: false);
            cleared.add(noteId);
          } catch (e) {
            if (e is CalendarAuthException) calendarNeedsAuth = true;
            // Calendar stays on: mark already-removed events for re-creation.
            for (final id in cleared) {
              await db.updateNoteGoogle(id, null, googleDirty: true);
            }
            await reload();
            return false;
          }
        }
      }
      await prefs.setBool(_calendarEnabledKey(currentUser.id), false);
      calendarEnabled = false;
      calendarNeedsAuth = false;
      await reload();
      _notify();
      return true;
    } finally {
      _calendarDisableInProgress = false;
    }
  }

  void _requestCalendarSync() {
    if (!calendarEnabled || user == null || calendar == null) return;
    unawaited(_reconcileCalendar());
  }

  Future<void> _reconcileCalendar() {
    if (_calendarDisableInProgress) return Future.value();
    final existing = _calendarRun;
    if (existing != null) {
      _calendarAgain = true;
      return existing;
    }
    final run = _doReconcileCalendar().whenComplete(() {
      _calendarRun = null;
    });
    _calendarRun = run;
    return run;
  }

  Future<void> _doReconcileCalendar() async {
    final currentUser = user;
    final calendarService = calendar;
    if (currentUser == null || calendarService == null || !calendarEnabled) {
      return;
    }
    calendarBusy = true;
    _notify();
    try {
      do {
        _calendarAgain = false;
        if (!calendarEnabled || user?.id != currentUser.id) break;
        final dirty = await db.googleDirtyNotes(currentUser.id);
        if (dirty.isEmpty) {
          calendarNeedsAuth = false;
          break;
        }
        final token = await auth.calendarAccessToken();
        if (token == null) {
          calendarNeedsAuth = true;
          break;
        }
        calendarNeedsAuth = false;

        for (final candidate in dirty) {
          if (!calendarEnabled ||
              user?.id != currentUser.id ||
              _calendarDisableInProgress) {
            break;
          }
          final freshRows = await db.db.query(
            'notes',
            where: 'id = ?',
            whereArgs: [candidate.id],
            limit: 1,
          );
          if (freshRows.isEmpty) continue;
          final note = NoteModel.fromDb(freshRows.first);
          if (!note.googleDirty) continue;
          final wantEvent =
              isNoteActive(note) &&
              note.reminderEnabled &&
              note.hasReminderSettings;
          try {
            if (!wantEvent) {
              final eventId = note.googleEventId;
              if (eventId != null) {
                await calendarService.deleteEvent(eventId);
              }
              await db.updateNoteGoogle(note.id, null, googleDirty: false);
            } else {
              String? eventId = note.googleEventId;
              if (eventId != null) {
                final updated = await calendarService.updateEvent(
                  note,
                  eventId,
                );
                if (!updated) eventId = null;
              }
              eventId ??= await calendarService.createEvent(note);
              await db.updateNoteGoogle(note.id, eventId, googleDirty: false);
            }
          } on CalendarAuthException {
            calendarNeedsAuth = true;
            break;
          } catch (e) {
            // Network/API error: keep google_dirty so it retries later.
            debugPrint('Calendar sync failed: $e');
            break;
          }
        }
      } while (_calendarAgain &&
          calendarEnabled &&
          !_calendarDisableInProgress);
    } finally {
      calendarBusy = false;
      if (user?.id == currentUser.id) {
        await reload();
        _scheduleSync();
      }
      _notify();
    }
  }

  // ---------------------------------------------------------------------------
  // Local data loading
  // ---------------------------------------------------------------------------

  Future<void> reload() async {
    final currentUser = user;
    if (currentUser == null) return;
    final results = await Future.wait([
      db.rowsForUser('folders', currentUser.id),
      db.rowsForUser('notes', currentUser.id),
      db.rowsForUser('checklist_items', currentUser.id),
      db.rowsForUser('note_images', currentUser.id),
      db.rowsForUser('labels', currentUser.id),
      db.rowsForUser('note_labels', currentUser.id),
    ]);
    if (user?.id != currentUser.id) return;

    folders =
        results[0].map(FolderModel.fromDb).where((f) => !f.deleted).toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notes = results[1].map(NoteModel.fromDb).where((n) => !n.deleted).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    checklistItems =
        results[2]
            .map(ChecklistItemModel.fromDb)
            .where((c) => !c.deleted)
            .toList()
          ..sort((a, b) {
            final byOrder = a.sortOrder.compareTo(b.sortOrder);
            return byOrder != 0 ? byOrder : a.createdAt.compareTo(b.createdAt);
          });
    images =
        results[3].map(NoteImageModel.fromDb).where((i) => !i.deleted).toList()
          ..sort((a, b) {
            final byOrder = a.sortOrder.compareTo(b.sortOrder);
            return byOrder != 0 ? byOrder : a.createdAt.compareTo(b.createdAt);
          });
    labels = results[4].map(LabelModel.fromDb).where((l) => !l.deleted).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    noteLabels = results[5]
        .map(NoteLabelModel.fromDb)
        .where((l) => !l.deleted)
        .toList();

    await _refreshCounters();
    _notify();
    unawaited(_scheduleNotificationsIfChanged());
    unawaited(HomeWidgetService.push(this));
  }

  Future<void> _refreshCounters() async {
    final currentUser = user;
    if (currentUser == null) return;
    pendingChanges = await db.pendingChangeCount(currentUser.id);
    final rows = await db.db.rawQuery(
      'SELECT COUNT(*) AS c FROM notes WHERE user_id = ? AND google_dirty = 1',
      [currentUser.id],
    );
    pendingCalendar = (rows.first['c'] as int?) ?? 0;
  }

  // ---------------------------------------------------------------------------
  // Notifications
  // ---------------------------------------------------------------------------

  String _reminderFingerprint() {
    final entries = <String>[];
    for (final note in notes) {
      if (!note.reminderEnabled && !note.hasReminderSettings) continue;
      entries.add(
        '${note.id}|${note.reminderEnabled ? 1 : 0}|${note.reminderAt ?? 0}|'
        '${note.reminderUnit ?? ''}|${note.reminderInterval ?? 0}|${note.updatedAt}',
      );
    }
    entries.sort();
    return entries.join(';');
  }

  Future<void> _scheduleNotificationsIfChanged() {
    final fingerprint = _reminderFingerprint();
    if (fingerprint == _lastReminderFingerprint) return _notifQueue;
    _notifQueue = _notifQueue.then((_) async {
      final currentUser = user;
      if (currentUser == null) return;
      // Re-check inside the queued task: another change may have happened.
      final latest = _reminderFingerprint();
      if (latest == _lastReminderFingerprint) return;
      try {
        await notifications.rescheduleAll(
          notes,
          titleBuilder: notificationTitleFor,
          bodyBuilder: notificationBodyFor,
        );
        _lastReminderFingerprint = latest;
      } catch (e) {
        debugPrint('Rescheduling notifications failed: $e');
      }
    });
    return _notifQueue;
  }

  // ---------------------------------------------------------------------------
  // Helpers / lookups
  // ---------------------------------------------------------------------------

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivitySub?.cancel();
    _syncTimer?.cancel();
    _syncTimer = null;
    super.dispose();
  }

  static ThemeMode _themeModeFromName(String? name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _calendarEnabledKey(String userId) =>
      'calendar_enabled_$userId';
  static String _lastSyncKey(String userId) => 'last_sync_$userId';

  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeMode == mode) return;
    themeMode = mode;
    await prefs.setString('theme_mode', mode.name);
    _notify();
  }

  FolderModel? folderById(String? id) {
    if (id == null) return null;
    for (final folder in folders) {
      if (folder.id == id) return folder;
    }
    return null;
  }

  NoteModel? noteById(String id) {
    for (final note in notes) {
      if (note.id == id) return note;
    }
    return null;
  }

  LabelModel? labelById(String id) {
    for (final label in labels) {
      if (label.id == id) return label;
    }
    return null;
  }

  List<NoteModel> get activeNotes =>
      notes.where((n) => !n.archived && n.trashedAt == null).toList();

  List<NoteModel> get pinnedNotes =>
      activeNotes.where((n) => n.pinned).toList();

  List<NoteModel> get unpinnedNotes =>
      activeNotes.where((n) => !n.pinned).toList();

  /// Whether a note is standalone: not placed in any existing folder. Notes
  /// with a missing folder are treated as standalone so they stay reachable.
  bool isUnfiled(NoteModel note) {
    final id = note.folderId;
    return id == null || folderById(id) == null;
  }

  /// Active standalone notes (newest first). Folder notes are never included:
  /// they belong to their folder only.
  List<NoteModel> get unfiledNotes => activeNotes.where(isUnfiled).toList();

  /// Notes listed in Home "Recent notes": active standalone notes with pinned
  /// ones first, matching the order of [notes].
  List<NoteModel> get homeNotes {
    final list = unfiledNotes;
    return [...list.where((n) => n.pinned), ...list.where((n) => !n.pinned)];
  }

  /// The note featured in the Home "Today" card: the most recently edited
  /// standalone note that has checklist text, or else the most recent
  /// standalone note so a new checklist can be started on it. Notes inside
  /// folders never feed Home's Today card.
  NoteModel? get todayFocusNote {
    final list = unfiledNotes
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    for (final note in list) {
      if (checklistFor(note.id).any((item) => item.text.trim().isNotEmpty)) {
        return note;
      }
    }
    return list.isEmpty ? null : list.first;
  }

  List<NoteModel> get archivedNotes =>
      notes.where((n) => n.archived && n.trashedAt == null).toList();

  List<NoteModel> get trashedNotes {
    final list = notes.where((n) => n.trashedAt != null).toList();
    list.sort((a, b) => (b.trashedAt ?? 0).compareTo(a.trashedAt ?? 0));
    return list;
  }

  List<NoteModel> notesInFolder(String folderId) {
    final list = activeNotes.where((n) => n.folderId == folderId).toList();
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  int activeNoteCountInFolder(String folderId) => notes
      .where(
        (n) => n.folderId == folderId && !n.archived && n.trashedAt == null,
      )
      .length;

  List<NoteModel> get reminderNotes => activeNotes
      .where(
        (n) =>
            n.reminderEnabled && n.hasReminderSettings && n.reminderAt != null,
      )
      .toList();

  List<ChecklistItemModel> checklistFor(String noteId) =>
      checklistItems.where((c) => c.noteId == noteId).toList();

  List<NoteImageModel> imagesFor(String noteId) =>
      images.where((i) => i.noteId == noteId).toList();

  List<LabelModel> labelsFor(String noteId) {
    final ids = <String>{};
    for (final link in noteLabels) {
      if (link.noteId == noteId) ids.add(link.labelId);
    }
    return labels.where((l) => ids.contains(l.id)).toList();
  }

  int noteCountForLabel(String labelId) {
    final noteIds = <String>{};
    for (final link in noteLabels) {
      if (link.labelId == labelId) noteIds.add(link.noteId);
    }
    var count = 0;
    for (final note in notes) {
      if (noteIds.contains(note.id) && note.trashedAt == null) count++;
    }
    return count;
  }

  String get userFirstName {
    final name = user?.name?.trim() ?? '';
    if (name.isNotEmpty) return name.split(RegExp(r'\s+')).first;
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return '';
  }

  bool isImageDownloading(String imageId) =>
      _downloadingImages.contains(imageId);

  /// Number of reminders currently due (used for the tab badge).
  int get reminderDueCount {
    final now = DateTime.now();
    var count = 0;
    for (final note in notes) {
      if (isReminderDue(note, now)) count++;
    }
    return count;
  }

  String? takePendingNoteId() {
    final id = pendingOpenNoteId;
    pendingOpenNoteId = null;
    return id;
  }

  bool takePendingCreateNote() {
    final value = pendingCreateNote;
    pendingCreateNote = false;
    return value;
  }

  bool takePendingGoHome() {
    final value = pendingGoHome;
    pendingGoHome = false;
    return value;
  }

  String? takePendingFolderId() {
    final value = pendingOpenFolderId;
    pendingOpenFolderId = null;
    return value;
  }

  /// Handles a tap coming from an Android home-screen widget. The request is
  /// queued so the Shell can act on it once the user is signed in.
  Future<void> handleWidgetAction(Object? args) async {
    if (args is! Map) return;
    final action = args['action'];
    final noteId = args['noteId'];
    final folderId = args['folderId'];
    if (action == 'new_note') {
      pendingCreateNote = true;
    } else if (action == 'open_note' && noteId is String) {
      pendingOpenNoteId = noteId;
    } else if (action == 'open_home') {
      pendingGoHome = true;
    } else if (action == 'open_folder' && folderId is String) {
      pendingOpenFolderId = folderId;
    } else {
      return;
    }
    _notify();
  }

  // ---------------------------------------------------------------------------
  // Note operations
  // ---------------------------------------------------------------------------

  Future<void> _saveNote(
    NoteModel updated, {
    bool touch = true,
    bool requestCalendar = false,
  }) async {
    final existing = noteById(updated.id);
    final restoring =
        existing != null &&
        existing.trashedAt != null &&
        updated.trashedAt == null;
    // A stale snapshot must never write a trashed note back as active. Only
    // an explicit restore (trashed -> not trashed) may do that.
    if (existing?.trashedAt != null && !restoring) return;
    final next = updated.copyWith(
      updatedAt: touch ? _now() : updated.updatedAt,
      dirty: true,
    );
    if (restoring) {
      await db.upsert('notes', next.toDb());
    } else {
      final values = next.toDb()..remove('id');
      final changed = await db.updateActiveNote(next.id, values);
      if (!changed) {
        // The note was moved to Trash (or deleted) while this edit was in
        // flight. Refresh from the database instead of resurrecting it.
        await reload();
        return;
      }
    }
    await reload();
    _scheduleSync();
    if (requestCalendar && next.googleDirty) _requestCalendarSync();
  }

  Future<NoteModel?> createNote({String? folderId}) async {
    final currentUser = user;
    if (currentUser == null) return null;
    final now = _now();
    final note = NoteModel(
      id: _uuid.v4(),
      userId: currentUser.id,
      folderId: folderId,
      bodyDelta: '[{"insert":"\\n"}]',
      createdAt: now,
      updatedAt: now,
      dirty: true,
    );
    await db.upsert('notes', note.toDb());
    await reload();
    _scheduleSync();
    return note;
  }

  Future<void> saveNoteContent(
    String noteId, {
    required String title,
    required String bodyDelta,
    required String bodyPlain,
  }) async {
    final note = noteById(noteId);
    // The editor flushes on dispose; if the note was trashed meanwhile its
    // pending autosave must be dropped instead of bringing the note back.
    if (note == null || note.trashedAt != null) return;
    if (note.title == title &&
        note.bodyDelta == bodyDelta &&
        note.bodyPlain == bodyPlain) {
      return;
    }
    await _saveNote(
      note.copyWith(title: title, bodyDelta: bodyDelta, bodyPlain: bodyPlain),
    );
  }

  Future<void> togglePin(String noteId) async {
    final note = noteById(noteId);
    if (note == null) return;
    await _saveNote(note.copyWith(pinned: !note.pinned));
  }

  Future<void> setNoteColor(String noteId, String color) async {
    final note = noteById(noteId);
    if (note == null) return;
    await _saveNote(note.copyWith(color: color));
  }

  Future<void> moveNoteToFolder(String noteId, String? folderId) async {
    final note = noteById(noteId);
    if (note == null) return;
    await _saveNote(note.copyWith(folderId: folderId));
  }

  Future<void> toggleArchive(String noteId) async {
    final note = noteById(noteId);
    if (note == null) return;
    await _saveNote(note.copyWith(archived: !note.archived));
  }

  Future<void> _saveTrashed(
    NoteModel note,
    int now, {
    required bool clearFolder,
  }) async {
    final reminderRelated =
        note.reminderEnabled ||
        note.reminderAt != null ||
        note.googleEventId != null;
    // Update only the trash columns so a concurrent content autosave or
    // checklist edit cannot be overwritten by this older snapshot, and the
    // note can never be trashed twice (which would change its updated_at).
    await db.trashNoteRow(
      note.id,
      now: now,
      googleDirty: note.googleDirty || reminderRelated,
      clearFolder: clearFolder,
    );
  }

  Future<void> trashNote(String noteId) async {
    final note = noteById(noteId);
    if (note == null || note.trashedAt != null) return;
    await _saveTrashed(note, _now(), clearFolder: false);
    await reload();
    _scheduleSync();
    _requestCalendarSync();
  }

  Future<void> restoreNote(String noteId) async {
    final note = noteById(noteId);
    if (note == null || note.trashedAt == null) return;
    var folderId = note.folderId;
    if (folderId != null && folderById(folderId) == null) folderId = null;
    final restored = note.copyWith(
      trashedAt: null,
      folderId: folderId,
      updatedAt: _now(),
      dirty: true,
      googleDirty: note.googleDirty || note.reminderEnabled,
    );
    await _saveNote(restored, touch: false, requestCalendar: true);
  }

  Future<void> deleteNoteForever(String noteId) async {
    final note = noteById(noteId);
    if (note == null) return;
    final now = _now();
    final childItems = checklistItems.where((c) => c.noteId == noteId).toList();
    final childImages = images.where((i) => i.noteId == noteId).toList();
    final childLinks = noteLabels.where((l) => l.noteId == noteId).toList();

    final deletedNote = note.copyWith(
      deleted: true,
      updatedAt: now,
      dirty: true,
      googleDirty: note.googleEventId != null || note.googleDirty,
    );
    await db.upsert('notes', deletedNote.toDb());

    if (childItems.isNotEmpty) {
      await db.upsertAll(
        'checklist_items',
        childItems
            .map(
              (item) => item
                  .copyWith(deleted: true, updatedAt: now, dirty: true)
                  .toDb(),
            )
            .toList(),
      );
    }
    if (childImages.isNotEmpty) {
      await db.upsertAll(
        'note_images',
        childImages
            .map(
              (image) => image
                  .copyWith(deleted: true, updatedAt: now, dirty: true)
                  .toDb(),
            )
            .toList(),
      );
      for (final image in childImages) {
        await _deleteLocalFile(image.localPath);
      }
    }
    if (childLinks.isNotEmpty) {
      await db.upsertAll(
        'note_labels',
        childLinks
            .map(
              (link) => link
                  .copyWith(deleted: true, updatedAt: now, dirty: true)
                  .toDb(),
            )
            .toList(),
      );
    }
    await reload();
    _scheduleSync();
    _requestCalendarSync();
  }

  /// Discards a note that was just created and closed while still blank.
  ///
  /// The editor already checked local title/body/checklist text; this method
  /// double-checks stored metadata and child rows so a note with any user
  /// intent (pin, colour, folder move, label, image, reminder or checklist
  /// text) is never removed.
  Future<void> discardBlankNewNote(
    String noteId, {
    String? initialFolderId,
  }) async {
    if (user == null) return;
    await reload();
    final note = noteById(noteId);
    if (note == null || note.trashedAt != null || note.archived) return;
    if (note.pinned ||
        note.color != 'default' ||
        note.folderId != initialFolderId ||
        note.reminderEnabled ||
        note.reminderAt != null ||
        note.googleEventId != null) {
      return;
    }
    if (imagesFor(noteId).isNotEmpty) return;
    if (labelsFor(noteId).isNotEmpty) return;
    if (checklistFor(noteId).any((item) => item.text.trim().isNotEmpty)) {
      return;
    }
    await deleteNoteForever(noteId);
  }

  Future<void> emptyTrash() async {
    final trashed = trashedNotes;
    for (final note in trashed) {
      await deleteNoteForever(note.id);
    }
  }

  // ---------------------------------------------------------------------------
  // Folders
  // ---------------------------------------------------------------------------

  Future<FolderModel?> createFolder({
    required String name,
    required String color,
  }) async {
    final currentUser = user;
    if (currentUser == null) return null;
    final now = _now();
    final folder = FolderModel(
      id: _uuid.v4(),
      userId: currentUser.id,
      name: name.trim(),
      color: color,
      createdAt: now,
      updatedAt: now,
      dirty: true,
    );
    await db.upsert('folders', folder.toDb());
    await reload();
    _scheduleSync();
    return folder;
  }

  Future<void> updateFolder(
    String folderId, {
    String? name,
    String? color,
  }) async {
    final folder = folderById(folderId);
    if (folder == null) return;
    final next = folder.copyWith(
      name: name?.trim() ?? folder.name,
      color: color ?? folder.color,
      updatedAt: _now(),
      dirty: true,
    );
    await db.upsert('folders', next.toDb());
    await reload();
    _scheduleSync();
  }

  Future<void> deleteFolder(String folderId) async {
    final folder = folderById(folderId);
    if (folder == null) return;
    final now = _now();
    final affected = notes
        .where((n) => n.folderId == folderId && n.trashedAt == null)
        .toList();
    for (final note in affected) {
      await _saveTrashed(note, now, clearFolder: true);
    }
    await db.upsert(
      'folders',
      folder.copyWith(deleted: true, updatedAt: now, dirty: true).toDb(),
    );
    await reload();
    _scheduleSync();
    if (affected.isNotEmpty) _requestCalendarSync();
  }

  // ---------------------------------------------------------------------------
  // Labels
  // ---------------------------------------------------------------------------

  Future<LabelModel?> createLabel({
    required String name,
    required String color,
  }) async {
    final currentUser = user;
    if (currentUser == null) return null;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    final now = _now();
    final label = LabelModel(
      id: _uuid.v4(),
      userId: currentUser.id,
      name: trimmed,
      color: color,
      createdAt: now,
      updatedAt: now,
      dirty: true,
    );
    await db.upsert('labels', label.toDb());
    await reload();
    _scheduleSync();
    return label;
  }

  Future<void> updateLabel(
    String labelId, {
    String? name,
    String? color,
  }) async {
    final label = labelById(labelId);
    if (label == null) return;
    final trimmed = name?.trim();
    final next = label.copyWith(
      name: (trimmed != null && trimmed.isNotEmpty) ? trimmed : label.name,
      color: color ?? label.color,
      updatedAt: _now(),
      dirty: true,
    );
    await db.upsert('labels', next.toDb());
    await reload();
    _scheduleSync();
  }

  Future<void> deleteLabel(String labelId) async {
    final label = labelById(labelId);
    if (label == null) return;
    final now = _now();
    await db.upsert(
      'labels',
      label.copyWith(deleted: true, updatedAt: now, dirty: true).toDb(),
    );
    final links = noteLabels.where((l) => l.labelId == labelId).toList();
    for (final link in links) {
      await db.upsert(
        'note_labels',
        link.copyWith(deleted: true, updatedAt: now, dirty: true).toDb(),
      );
    }
    await reload();
    _scheduleSync();
  }

  Future<void> toggleNoteLabel(String noteId, String labelId) async {
    final currentUser = user;
    if (currentUser == null) return;
    NoteLabelModel? existing;
    for (final link in noteLabels) {
      if (link.noteId == noteId && link.labelId == labelId) {
        existing = link;
        break;
      }
    }
    final now = _now();
    if (existing == null) {
      final link = NoteLabelModel(
        noteId: noteId,
        labelId: labelId,
        userId: currentUser.id,
        createdAt: now,
        updatedAt: now,
        dirty: true,
      );
      await db.upsert('note_labels', link.toDb());
    } else {
      await db.upsert(
        'note_labels',
        existing.copyWith(deleted: true, updatedAt: now, dirty: true).toDb(),
      );
    }
    await reload();
    _scheduleSync();
  }

  // ---------------------------------------------------------------------------
  // Checklist items
  // ---------------------------------------------------------------------------

  Future<void> _touchNote(String noteId) async {
    final note = noteById(noteId);
    if (note == null) return;
    await db.upsert(
      'notes',
      note.copyWith(updatedAt: _now(), dirty: true).toDb(),
    );
  }

  Future<void> addChecklistItem(String noteId) async {
    final currentUser = user;
    if (currentUser == null) return;
    final now = _now();
    final items = checklistFor(noteId);
    var sortOrder = 0;
    for (final item in items) {
      if (item.sortOrder >= sortOrder) sortOrder = item.sortOrder + 1;
    }
    final item = ChecklistItemModel(
      id: _uuid.v4(),
      userId: currentUser.id,
      noteId: noteId,
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
      dirty: true,
    );
    await db.upsert('checklist_items', item.toDb());
    await _touchNote(noteId);
    await reload();
    _scheduleSync();
  }

  Future<void> updateChecklistItem(
    String itemId, {
    String? text,
    bool? checked,
  }) async {
    ChecklistItemModel? item;
    for (final candidate in checklistItems) {
      if (candidate.id == itemId) {
        item = candidate;
        break;
      }
    }
    if (item == null) return;
    if ((text == null || item.text == text) &&
        (checked == null || item.checked == checked)) {
      return;
    }
    final next = item.copyWith(
      text: text ?? item.text,
      checked: checked ?? item.checked,
      updatedAt: _now(),
      dirty: true,
    );
    await db.upsert('checklist_items', next.toDb());
    await _touchNote(item.noteId);
    await reload();
    _scheduleSync();
  }

  Future<void> deleteChecklistItem(String itemId) async {
    ChecklistItemModel? item;
    for (final candidate in checklistItems) {
      if (candidate.id == itemId) {
        item = candidate;
        break;
      }
    }
    if (item == null) return;
    await db.upsert(
      'checklist_items',
      item.copyWith(deleted: true, updatedAt: _now(), dirty: true).toDb(),
    );
    await _touchNote(item.noteId);
    await reload();
    _scheduleSync();
  }

  // ---------------------------------------------------------------------------
  // Images
  // ---------------------------------------------------------------------------

  Future<void> _deleteLocalFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Ignore: the file may already be gone.
    }
  }

  Future<NoteImageModel?> addImage(String noteId, XFile picked) async {
    final currentUser = user;
    if (currentUser == null) return null;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'note_images', currentUser.id));
      if (!await dir.exists()) await dir.create(recursive: true);
      final now = _now();
      final id = _uuid.v4();
      var ext = p.extension(picked.path).toLowerCase();
      if (ext.isEmpty || ext.length > 6) ext = '.jpg';
      final destPath = p.join(dir.path, '$id$ext');
      await File(picked.path).copy(destPath);

      var sortOrder = 0;
      for (final image in imagesFor(noteId)) {
        if (image.sortOrder >= sortOrder) sortOrder = image.sortOrder + 1;
      }
      final image = NoteImageModel(
        id: id,
        userId: currentUser.id,
        noteId: noteId,
        localPath: destPath,
        sortOrder: sortOrder,
        createdAt: now,
        updatedAt: now,
        dirty: true,
      );
      await db.upsert('note_images', image.toDb());
      await _touchNote(noteId);
      await reload();
      _scheduleSync();
      return image;
    } catch (e) {
      debugPrint('Adding image failed: $e');
      return null;
    }
  }

  Future<void> removeImage(String imageId) async {
    NoteImageModel? image;
    for (final candidate in images) {
      if (candidate.id == imageId) {
        image = candidate;
        break;
      }
    }
    if (image == null) return;
    final now = _now();
    await db.upsert(
      'note_images',
      image.copyWith(deleted: true, updatedAt: now, dirty: true).toDb(),
    );
    await _deleteLocalFile(image.localPath);
    await _touchNote(image.noteId);
    await reload();
    _scheduleSync();
  }

  /// Downloads an image that came from another device into the local images
  /// folder. Safe to call repeatedly.
  Future<void> ensureImageDownloaded(NoteImageModel image) async {
    final currentUser = user;
    final syncService = sync;
    if (currentUser == null ||
        syncService == null ||
        image.remotePath == null) {
      return;
    }
    if (_downloadingImages.contains(image.id)) return;
    _downloadingImages.add(image.id);
    _notify();
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'note_images', image.userId));
      if (!await dir.exists()) await dir.create(recursive: true);
      final ext = p.extension(image.remotePath!).isEmpty
          ? '.jpg'
          : p.extension(image.remotePath!).toLowerCase();
      final localPath = p.join(dir.path, '${image.id}$ext');
      final bytes = await syncService.downloadImage(image.remotePath!);
      await File(localPath).writeAsBytes(bytes, flush: true);
      await db.updateImageLocalPath(image.id, localPath);
      images = images
          .map(
            (item) => item.id == image.id
                ? item.copyWith(localPath: localPath)
                : item,
          )
          .toList();
      _notify();
    } catch (e) {
      debugPrint('Downloading image failed: $e');
    } finally {
      _downloadingImages.remove(image.id);
      _notify();
    }
  }

  // ---------------------------------------------------------------------------
  // Reminders
  // ---------------------------------------------------------------------------

  Future<bool> ensureNotificationPermission() async {
    try {
      return await notifications.requestPermission();
    } catch (_) {
      return true;
    }
  }

  Future<void> saveReminder(
    String noteId, {
    required DateTime start,
    required ReminderUnit unit,
    required int interval,
  }) async {
    final note = noteById(noteId);
    if (note == null) return;
    final safeInterval = interval.clamp(1, 999);
    final next = note.copyWith(
      reminderEnabled: true,
      reminderAt: start.millisecondsSinceEpoch,
      reminderUnit: unit.key,
      reminderInterval: safeInterval,
      reminderDoneUntil: null,
      googleDirty: true,
      updatedAt: _now(),
      dirty: true,
    );
    await db.upsert('notes', next.toDb());
    await reload();
    _scheduleSync();
    _requestCalendarSync();
  }

  Future<void> disableReminder(String noteId) async {
    final note = noteById(noteId);
    if (note == null) return;
    final next = note.copyWith(
      reminderEnabled: false,
      reminderDoneUntil: null,
      googleDirty: true,
      updatedAt: _now(),
      dirty: true,
    );
    await db.upsert('notes', next.toDb());
    await reload();
    _scheduleSync();
    _requestCalendarSync();
  }

  Future<void> markReminderDone(String noteId) async {
    final note = noteById(noteId);
    if (note == null) return;
    final occurrence = dueOccurrence(note, DateTime.now());
    if (occurrence == null) return;
    final next = note.copyWith(
      reminderDoneUntil: occurrence.millisecondsSinceEpoch,
      updatedAt: _now(),
      dirty: true,
    );
    await db.upsert('notes', next.toDb());
    await reload();
    _scheduleSync();
  }
}
