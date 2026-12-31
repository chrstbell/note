package id.chrstbell.note.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Bundle

/**
 * Shared provider plumbing: every concrete provider renders itself through
 * [NoteWidgetRenderer] on update and whenever the launcher reports a resize
 * (used by the resizable widget to switch between its responsive shells).
 */
abstract class NoteWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val snapshot = NoteWidgetUpdater.loadSnapshot(context)
        for (id in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(id)
            NoteWidgetUpdater.updateWidget(context, javaClass, id, options, snapshot)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        NoteWidgetUpdater.updateWidget(context, javaClass, appWidgetId, newOptions)
    }
}

/** 1x1 quick-add tile. */
class QuickAddWidgetProvider : NoteWidgetProvider()

/** 2x1 "New note" bar. */
class NewNoteWidgetProvider : NoteWidgetProvider()

/** 4x2 Today checklist card (standalone to-dos only). */
class TodayWidgetProvider : NoteWidgetProvider()

/** 4x2 Recent notes card (standalone notes only). */
class RecentWidgetProvider : NoteWidgetProvider()

/** User-resizable Today / notes / quick-capture widget. */
class ResizableNoteWidgetProvider : NoteWidgetProvider()

/** User-resizable Folders & recent notes widget. */
class FoldersRecentWidgetProvider : NoteWidgetProvider()

/**
 * Handles taps on Today-style widgets without bringing the app to the front:
 *  - the arrow flips the completed-items view;
 *  - checklist rows toggle their item directly in the local database.
 */
class TodayToggleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        when (intent?.action) {
            ACTION_TOGGLE_COMPLETED -> NoteWidgetUpdater.toggleCompleted(context)
            ACTION_TOGGLE_ITEM -> {
                val itemId = intent.getStringExtra(EXTRA_ITEM_ID).orEmpty()
                val noteId = intent.getStringExtra(EXTRA_NOTE_ID)
                if (itemId.isEmpty()) return
                val pending = goAsync()
                val app = context.applicationContext
                Thread {
                    try {
                        NoteWidgetUpdater.toggleTodayItem(app, itemId, noteId)
                    } catch (_: Exception) {
                        // Never crash the process from a widget tap.
                    } finally {
                        pending.finish()
                    }
                }.start()
            }
        }
    }

    companion object {
        const val ACTION_TOGGLE_COMPLETED = "id.chrstbell.note.action.TOGGLE_COMPLETED"
        const val ACTION_TOGGLE_ITEM = "id.chrstbell.note.action.TOGGLE_ITEM"
        const val EXTRA_ITEM_ID = "id.chrstbell.note.WIDGET_ITEM_ID"
        const val EXTRA_NOTE_ID = "id.chrstbell.note.WIDGET_ITEM_NOTE_ID"
    }
}
