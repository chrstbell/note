package id.chrstbell.note.widgets

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.os.Bundle
import id.chrstbell.note.R
import java.io.File

/**
 * Stores the latest snapshot pushed by Flutter in the app's own preferences
 * and refreshes every widget instance of every provider.
 */
object NoteWidgetUpdater {
    private const val PREFS = "note_widget_data"
    private const val KEY_SNAPSHOT = "snapshot"
    private const val KEY_SHOW_COMPLETED = "show_completed"
    private const val KEY_PENDING_LOCAL_EDITS = "pending_local_edits"

    private val PROVIDERS = listOf(
        QuickAddWidgetProvider::class.java,
        NewNoteWidgetProvider::class.java,
        TodayWidgetProvider::class.java,
        RecentWidgetProvider::class.java,
        ResizableNoteWidgetProvider::class.java,
        FoldersRecentWidgetProvider::class.java,
    )

    @Synchronized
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
    @Synchronized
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

    /**
     * Checks or unchecks one Today checklist item straight from the widget.
     *
     * The app's local SQLite database is the source of truth, so the change is
     * written there (flagged dirty for the next Supabase sync) and the stored
     * widget snapshot is refreshed in the same way Flutter would order it.
     * Called from a broadcast PendingIntent and runs off the main thread.
     */
    @Synchronized
    fun toggleTodayItem(context: Context, itemId: String, fallbackNoteId: String?) {
        if (itemId.isEmpty()) return
        val app = context.applicationContext
        val nextChecked = toggleChecklistItemInDatabase(app, itemId, fallbackNoteId) ?: return
        val snapshot = loadSnapshot(app)
        val current = snapshot.today.firstOrNull { it.id == itemId } ?: return
        val updated = if (current.checked == nextChecked) {
            snapshot
        } else {
            snapshot.toggleToday(itemId) ?: return
        }
        saveSnapshotAndUpdate(app, updated.toJson())
        app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_PENDING_LOCAL_EDITS, true)
            .apply()
    }

    /**
     * Returns true once after a widget toggled a checklist item, so the app
     * can reload its in-memory data and queue the change for sync when it
     * comes back to the foreground.
     */
    fun consumePendingLocalEdits(context: Context): Boolean {
        val prefs = context.applicationContext
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val pending = prefs.getBoolean(KEY_PENDING_LOCAL_EDITS, false)
        if (pending) {
            prefs.edit().putBoolean(KEY_PENDING_LOCAL_EDITS, false).apply()
        }
        return pending
    }

    /**
     * Flips `checked` in the app's sqflite database and marks the item, its
     * note and the timestamp dirty, mirroring AppController.updateChecklistItem.
     * Returns the new checked value, or null when the item is missing.
     */
    private fun toggleChecklistItemInDatabase(
        context: Context,
        itemId: String,
        fallbackNoteId: String?,
    ): Boolean? {
        val file: File = context.getDatabasePath("note.db")
        if (!file.exists()) return null
        var opened: SQLiteDatabase? = null
        return try {
            val db = SQLiteDatabase.openDatabase(
                file.path,
                null,
                SQLiteDatabase.OPEN_READWRITE,
            )
            opened = db
            db.execSQL("PRAGMA busy_timeout = 3000")
            var noteId: String
            var checked: Boolean
            db.rawQuery(
                "SELECT note_id, checked FROM checklist_items WHERE id = ? AND deleted = 0",
                arrayOf(itemId),
            ).use { cursor ->
                if (!cursor.moveToFirst()) return null
                noteId = cursor.getString(0)
                checked = cursor.getInt(1) != 0
            }
            val next = !checked
            val now = System.currentTimeMillis()
            val itemValues = ContentValues().apply {
                put("checked", if (next) 1 else 0)
                put("updated_at", now)
                put("dirty", 1)
            }
            db.update("checklist_items", itemValues, "id = ?", arrayOf(itemId))
            val touchNoteId = noteId.ifBlank { fallbackNoteId.orEmpty() }
            if (touchNoteId.isNotEmpty()) {
                val noteValues = ContentValues().apply {
                    put("updated_at", now)
                    put("dirty", 1)
                }
                db.update("notes", noteValues, "id = ?", arrayOf(touchNoteId))
            }
            next
        } catch (_: Exception) {
            null
        } finally {
            try {
                opened?.close()
            } catch (_: Exception) {
                // Ignore close failures after a failed toggle.
            }
        }
    }

    /**
     * Renders one widget instance and, for Today-style widgets, asks the
     * launcher to reload its collection rows.
     */
    fun updateWidget(
        context: Context,
        provider: Class<*>,
        appWidgetId: Int,
        options: Bundle?,
        snapshot: WidgetSnapshot = loadSnapshot(context),
    ) {
        val app = context.applicationContext
        val manager = AppWidgetManager.getInstance(app) ?: return
        val views = NoteWidgetRenderer.render(app, provider, appWidgetId, options, snapshot) ?: return
        manager.updateAppWidget(appWidgetId, views)
        for (viewId in collectionViewIds(provider)) {
            manager.notifyAppWidgetViewDataChanged(appWidgetId, viewId)
        }
    }

    fun updateAll(context: Context) {
        val app = context.applicationContext
        val manager = AppWidgetManager.getInstance(app) ?: return
        val snapshot = loadSnapshot(app)
        for (provider in PROVIDERS) {
            val ids = manager.getAppWidgetIds(ComponentName(app, provider))
            for (id in ids) {
                val options = manager.getAppWidgetOptions(id)
                updateWidget(app, provider, id, options, snapshot)
            }
        }
    }

    private fun collectionViewIds(provider: Class<*>): IntArray = when (provider) {
        TodayWidgetProvider::class.java -> intArrayOf(R.id.widget_rows)
        ResizableNoteWidgetProvider::class.java -> intArrayOf(
            R.id.res_today_rows,
            R.id.res_white_today_rows,
        )
        else -> intArrayOf()
    }
}
