package id.chrstbell.note.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import id.chrstbell.note.R

/**
 * Backs the scrollable Today checklist used by the Today widget and the
 * Today shells of the resizable widget. Each ListView gets a distinct adapter
 * Intent (unique data URI + styling extras) so launchers keep the adapters
 * apart and the rows match the card they sit in.
 */
class NoteWidgetRemoteViewsService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return NoteWidgetRemoteViewsFactory(applicationContext, intent)
    }

    companion object {
        private const val EXTRA_SOFT_ROWS = "id.chrstbell.note.widget.SOFT_ROWS"
        private const val EXTRA_TEXT_SP = "id.chrstbell.note.widget.TEXT_SP"
        private const val EXTRA_TEXT_MAX_DP = "id.chrstbell.note.widget.TEXT_MAX_DP"

        fun adapterIntent(
            context: Context,
            appWidgetId: Int,
            mode: String,
            softRows: Boolean,
            textSp: Float,
            textMaxDp: Int,
        ): Intent {
            return Intent(context, NoteWidgetRemoteViewsService::class.java).apply {
                data = Uri.parse("note://widget/today/$appWidgetId/$mode")
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                putExtra(EXTRA_SOFT_ROWS, softRows)
                putExtra(EXTRA_TEXT_SP, textSp)
                putExtra(EXTRA_TEXT_MAX_DP, textMaxDp)
            }
        }
    }

    private class NoteWidgetRemoteViewsFactory(
        private val context: Context,
        intent: Intent,
    ) : RemoteViewsFactory {
        private val softRows = intent.getBooleanExtra(EXTRA_SOFT_ROWS, false)
        private val textSp = intent.getFloatExtra(EXTRA_TEXT_SP, 13.5f)
        private val textMaxDp = intent.getIntExtra(EXTRA_TEXT_MAX_DP, 200)
        private var rows: List<TodayItem> = emptyList()
        private var showingCompleted = false
        private var palette = WidgetPalette.from(context)

        override fun onCreate() {
            palette = WidgetPalette.from(context)
        }

        override fun onDataSetChanged() {
            val snapshot = NoteWidgetUpdater.loadSnapshot(context)
            val expanded = snapshot.signedIn && NoteWidgetUpdater.isShowingCompleted(context)
            val completed = snapshot.completedToday
            showingCompleted = expanded && completed.isNotEmpty()
            rows = when {
                !snapshot.signedIn -> emptyList()
                showingCompleted -> completed
                else -> snapshot.activeToday
            }
            palette = WidgetPalette.from(context)
        }

        override fun onDestroy() {
            rows = emptyList()
        }

        override fun getCount(): Int = rows.size

        override fun getViewAt(position: Int): RemoteViews {
            val item = rows.getOrNull(position)
                ?: return RemoteViews(context.packageName, R.layout.widget_part_empty_text)
            val row = RemoteViews(
                context.packageName,
                if (softRows) R.layout.widget_part_check_row_soft else R.layout.widget_part_check_row,
            )
            NoteWidgetRenderer.bindChecklistRow(
                context = context,
                row = row,
                item = item,
                checked = showingCompleted,
                textSp = textSp,
                textMaxDp = textMaxDp,
                palette = palette,
            )
            // Collection rows must expose the fill-in tag on their root view:
            // the collection's OnItemClickListener searches the row root
            // subtree for it, and launchers only dispatch item clicks there.
            row.setOnClickFillInIntent(
                R.id.row_root,
                Intent().apply {
                    putExtra(TodayToggleReceiver.EXTRA_ITEM_ID, item.id)
                    putExtra(TodayToggleReceiver.EXTRA_NOTE_ID, item.noteId)
                },
            )
            return row
        }

        override fun getLoadingView(): RemoteViews? = null

        override fun getViewTypeCount(): Int = 1

        override fun getItemId(position: Int): Long = position.toLong()

        override fun hasStableIds(): Boolean = false
    }
}
