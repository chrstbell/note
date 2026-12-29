package id.chrstbell.note.widgets

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context

/**
 * Stores the latest snapshot pushed by Flutter in the app's own preferences
 * and refreshes every widget instance of every provider.
 */
object NoteWidgetUpdater {
    private const val PREFS = "note_widget_data"
    private const val KEY_SNAPSHOT = "snapshot"
    private const val KEY_SHOW_COMPLETED = "show_completed"

    private val PROVIDERS = listOf(
        QuickAddWidgetProvider::class.java,
        NewNoteWidgetProvider::class.java,
        TodayWidgetProvider::class.java,
        RecentWidgetProvider::class.java,
        ResizableNoteWidgetProvider::class.java,
        FoldersRecentWidgetProvider::class.java,
    )

    fun saveSnapshotAndUpdate(context: Context, snapshot: String) {
        val app = context.applicationContext
        val prefs = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val editor = prefs.edit().putString(KEY_SNAPSHOT, snapshot)
        // Never leave the completed view switched on when there is nothing
        // completed to show; otherwise it would pop open on its own as soon
        // as a future item gets ticked off.
        if (WidgetSnapshot.parse(snapshot).completedToday.isEmpty()) {
            editor.putBoolean(KEY_SHOW_COMPLETED, false)
        }
        editor.apply()
        updateAll(app)
    }

    fun loadSnapshot(context: Context): WidgetSnapshot {
        val raw = context.applicationContext
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_SNAPSHOT, null)
        return WidgetSnapshot.parse(raw)
    }

    /** Whether Today-style widgets currently reveal completed items. */
    fun isShowingCompleted(context: Context): Boolean {
        return context.applicationContext
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getBoolean(KEY_SHOW_COMPLETED, false)
    }

    /**
     * Reveals or hides completed Today items on every Today-style widget.
     * Called from the arrow button's broadcast PendingIntent, without
     * opening the app.
     */
    fun toggleCompleted(context: Context) {
        val app = context.applicationContext
        val snapshot = loadSnapshot(app)
        if (!snapshot.signedIn || snapshot.completedToday.isEmpty()) return
        val prefs = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean(KEY_SHOW_COMPLETED, !prefs.getBoolean(KEY_SHOW_COMPLETED, false))
            .apply()
        updateAll(app)
    }

    fun updateAll(context: Context) {
        val app = context.applicationContext
        val manager = AppWidgetManager.getInstance(app) ?: return
        val snapshot = loadSnapshot(app)
        for (provider in PROVIDERS) {
            val ids = manager.getAppWidgetIds(ComponentName(app, provider))
            for (id in ids) {
                val options = manager.getAppWidgetOptions(id)
                val views = NoteWidgetRenderer.render(app, provider, options, snapshot) ?: continue
                manager.updateAppWidget(id, views)
            }
        }
    }
}
