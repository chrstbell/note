import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/app_controller.dart';

/// Bridge between the Flutter app and the native Android home-screen widgets.
///
/// The widgets are drawn natively (RemoteViews) from a small JSON snapshot.
/// Dart pushes a fresh snapshot whenever local data changes and receives the
/// taps users make on the widgets (new note, open note, open Home).
class HomeWidgetService {
  HomeWidgetService._();

  static const MethodChannel _channel = MethodChannel(
    'id.chrstbell.note/widgets',
  );
  static bool _attached = false;

  /// Cap for the folders list shown by the Folders & notes widget. No widget
  /// can show more folder chips / rows than this.
  static const int maxFolders = 12;

  /// Registers the widget tap handler and asks the native side for the action
  /// that launched the app, if it was opened from a widget.
  static void attach(AppController controller) {
    if (_attached) return;
    _attached = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetAction') {
        await controller.handleWidgetAction(call.arguments);
      }
      return null;
    });
    unawaited(_takeLaunchAction(controller));
  }

  static Future<void> _takeLaunchAction(AppController controller) async {
    try {
      final action = await _channel.invokeMethod<Object?>('widgetsReady');
      if (action != null) await controller.handleWidgetAction(action);
    } catch (_) {
      // Not running on Android with widgets available.
    }
  }

  /// Whether a widget toggled a checklist item since the app was last
  /// foregrounded. Consumed once so the app can reload and queue a sync.
  static Future<bool> consumeLocalEdits() async {
    if (!_attached) return false;
    try {
      return await _channel.invokeMethod<bool>('consumeLocalWidgetEdits') ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Pushes the current widget snapshot to the native widgets. Safe to call
  /// from tests and on platforms without the channel.
  static Future<void> push(AppController controller) async {
    if (!_attached) return;
    try {
      await _channel.invokeMethod<void>('updateWidgets', {
        'snapshot': jsonEncode(buildWidgetSnapshot(controller)),
      });
    } catch (e) {
      debugPrint('Widget update failed: $e');
    }
  }

  /// Builds the data shown by the home-screen widgets.
  ///
  /// Widgets mirror Home only: `today` comes from the standalone note featured
  /// in the Today card and `recent` lists standalone notes (pinned first).
  /// Notes inside folders are never sent to the widgets as notes; `folders`
  /// carries the folder names and their active note counts instead so the
  /// Folders & notes widget can open them.
  ///
  /// Today items are ordered with the still-open (unchecked) items first and
  /// the completed (checked) ones after them. Completed items are not deleted:
  /// the widgets only hide them until the arrow on the Today card reveals
  /// them. The [checked] flag on each entry lets the native side split the
  /// two groups again.
  @visibleForTesting
  static Map<String, Object?> buildWidgetSnapshot(AppController c) {
    final active = <Map<String, Object?>>[];
    final completed = <Map<String, Object?>>[];
    final focus = c.user == null ? null : c.todayFocusNote;
    if (focus != null) {
      for (final item in c.checklistFor(focus.id)) {
        final text = item.text.trim();
        if (text.isEmpty) continue;
        final entry = <String, Object?>{
          'id': item.id,
          'noteId': focus.id,
          'text': text,
          'checked': item.checked,
        };
        // The Today widget's checklist scrolls, so every item is sent
        // instead of truncating to the rows that fit at once.
        if (item.checked) {
          completed.add(entry);
        } else {
          active.add(entry);
        }
      }
    }
    final today = [...active, ...completed];

    final recent = <Map<String, Object?>>[];
    if (c.user != null) {
      for (final note in c.homeNotes.take(6)) {
        var preview = note.bodyPlain.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (preview.isEmpty) {
          for (final item in c.checklistFor(note.id)) {
            final text = item.text.trim();
            if (text.isNotEmpty) {
              preview = text;
              break;
            }
          }
        }
        if (preview.length > 90) preview = '${preview.substring(0, 90)}…';
        recent.add({
          'id': note.id,
          'title': note.title.trim(),
          'preview': preview,
          'pinned': note.pinned,
        });
      }
    }

    final folders = <Map<String, Object?>>[];
    if (c.user != null) {
      for (final folder in c.folders.take(maxFolders)) {
        folders.add({
          'id': folder.id,
          'name': folder.name.trim(),
          'count': c.activeNoteCountInFolder(folder.id),
        });
      }
    }

    return {
      'signedIn': c.user != null,
      'todayNoteId': focus?.id,
      'today': today,
      'recent': recent,
      'folders': folders,
    };
  }
}
