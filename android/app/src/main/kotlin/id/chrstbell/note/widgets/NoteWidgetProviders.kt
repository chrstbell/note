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
            val views = NoteWidgetRenderer.render(context, javaClass, options, snapshot) ?: continue
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        val snapshot = NoteWidgetUpdater.loadSnapshot(context)
        val views = NoteWidgetRenderer.render(context, javaClass, newOptions, snapshot) ?: return
        appWidgetManager.updateAppWidget(appWidgetId, views)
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
 * Handles the arrow tap on Today-style widgets: flips the completed-items
 * view and re-renders every widget, without bringing the app to the front.
 */
class TodayToggleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        NoteWidgetUpdater.toggleCompleted(context)
    }

    companion object {
        const val ACTION_TOGGLE_COMPLETED = "id.chrstbell.note.action.TOGGLE_COMPLETED"
    }
}
