package id.chrstbell.note.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import id.chrstbell.note.MainActivity
import id.chrstbell.note.R
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Draws every home-screen widget in the app's blue/lime design.
 *
 * Colors, radii, paddings and type scale mirror the Flutter Home screen:
 * lime Today cards (26dp radius) with white rounded checklist rows, white
 * Recent notes cards and navy quick-capture bars. Text is rendered with the
 * app's Plus Jakarta Sans through [WidgetText] so launchers show the same
 * typography as the app itself.
 *
 * Completed checklist items are kept (never deleted): the Today card shows
 * only the open items and the arrow button reveals all completed ones.
 */
object NoteWidgetRenderer {
    private const val COLOR_INK = 0xFF141B34.toInt()
    private const val COLOR_MUTED = 0xFF67728C.toInt()
    private const val COLOR_DONE = 0xFF7C8AA8.toInt()
    private const val COLOR_LIME = 0xFFC6F16D.toInt()
    private const val COLOR_WHITE = 0xFFFFFFFF.toInt()
    private const val COLOR_SUBTITLE = 0xFFA9B8D8.toInt()

    // Ink at 66% opacity, drawn over the lime card (matches the app's date).
    private const val COLOR_DATE = 0xA8141B34.toInt()

    private const val DEFAULT_WIDTH_DP = 320
    private const val DEFAULT_HEIGHT_DP = 170

    /** Layout ids shared by the Today, resizable-Today and combined cards. */
    private data class TodayIds(
        val headerText: Int,
        val arrow: Int,
        val arrowIcon: Int,
        val badge: Int,
        val date: Int,
        val title: Int,
        val rows: Int,
        val rowSaltBase: Int,
    )

    private val TODAY_IDS = TodayIds(
        headerText = R.id.widget_today_header_text,
        arrow = R.id.widget_today_arrow,
        arrowIcon = R.id.widget_today_arrow_icon,
        badge = R.id.widget_today_badge,
        date = R.id.widget_today_date,
        title = R.id.widget_today_title,
        rows = R.id.widget_rows,
        rowSaltBase = 100,
    )

    private val RES_TODAY_IDS = TodayIds(
        headerText = R.id.res_today_header_text,
        arrow = R.id.res_today_arrow,
        arrowIcon = R.id.res_today_arrow_icon,
        badge = R.id.res_today_badge,
        date = R.id.res_today_date,
        title = R.id.res_today_title,
        rows = R.id.res_today_rows,
        rowSaltBase = 500,
    )

    private val RES_WHITE_IDS = TodayIds(
        headerText = R.id.res_white_header_text,
        arrow = R.id.res_white_arrow,
        arrowIcon = R.id.res_white_arrow_icon,
        badge = R.id.res_white_badge,
        date = R.id.res_white_date,
        title = R.id.res_white_title,
        rows = R.id.res_white_today_rows,
        rowSaltBase = 900,
    )

    fun render(
        context: Context,
        cls: Class<*>,
        options: Bundle?,
        snapshot: WidgetSnapshot,
    ): RemoteViews? {
        val width = widthDp(options)
        val height = heightDp(options)
        return when (cls) {
            QuickAddWidgetProvider::class.java -> quickAdd(context, width)
            NewNoteWidgetProvider::class.java -> newNoteBar(context, width)
            TodayWidgetProvider::class.java -> todayWidget(context, snapshot, width, height)
            RecentWidgetProvider::class.java -> recentWidget(context, snapshot, width, height)
            ResizableNoteWidgetProvider::class.java -> resizable(context, snapshot, width, height)
            FoldersRecentWidgetProvider::class.java -> foldersRecentWidget(context, snapshot, width, height)
            else -> null
        }
    }

    // -------------------------------------------------------------------------
    // Fixed-size widgets
    // -------------------------------------------------------------------------

    /** 1x1 white tile with the app's navy/lime plus button: starts a new note. */
    private fun quickAdd(context: Context, widthDp: Int): RemoteViews {
        val root = RemoteViews(context.packageName, R.layout.widget_quick_add)
        val labelMax = (widthDp - 16).coerceAtLeast(24)
        bindText(
            root, R.id.widget_quick_label, context,
            context.getString(R.string.widget_brand),
            12f, WidgetWeight.EXTRABOLD, COLOR_INK, labelMax, letterSpacing = -0.01f,
        )
        root.setOnClickPendingIntent(
            R.id.widget_root,
            openIntent(context, MainActivity.ACTION_NEW_NOTE, null, 40),
        )
        root.setContentDescription(R.id.widget_root, context.getString(R.string.widget_new_note))
        return root
    }

    /** 2x1 navy bar: lime plus, "New note", "Quick capture". */
    private fun newNoteBar(context: Context, widthDp: Int): RemoteViews {
        val root = RemoteViews(context.packageName, R.layout.widget_new_note)
        bindBar(context, root, R.id.bar_title, R.id.bar_subtitle, widthDp)
        root.setOnClickPendingIntent(
            R.id.widget_root,
            openIntent(context, MainActivity.ACTION_NEW_NOTE, null, 41),
        )
        root.setContentDescription(R.id.widget_root, context.getString(R.string.widget_new_note))
        return root
    }

    /** 4x2 lime Today card with the standalone checklist of the focus note. */
    private fun todayWidget(
        context: Context,
        snapshot: WidgetSnapshot,
        widthDp: Int,
        heightDp: Int,
    ): RemoteViews {
        val root = RemoteViews(context.packageName, R.layout.widget_today)
        bindTodayCard(
            context = context,
            root = root,
            ids = TODAY_IDS,
            snapshot = snapshot,
            cardWidthDp = widthDp,
            cardPaddingH = 14,
            headerArrowDp = 44,
            titleSp = 20.5f,
            dateSp = 10f,
            rowTextSp = 13.5f,
            softRows = false,
            circleDp = 26,
            gapDp = 9,
            rowPaddingH = 19,
            maxRows = maxTodayRows(heightDp),
        )
        return root
    }

    /** 4x2 white card with the header and the latest standalone notes. */
    private fun recentWidget(
        context: Context,
        snapshot: WidgetSnapshot,
        widthDp: Int,
        heightDp: Int,
    ): RemoteViews {
        val root = RemoteViews(context.packageName, R.layout.widget_recent)
        root.setOnClickPendingIntent(
            R.id.widget_recent_header,
            openIntent(context, MainActivity.ACTION_OPEN_HOME, null, 10),
        )
        root.setContentDescription(
            R.id.widget_recent_header,
            context.getString(R.string.widget_open_recent),
        )
        val countWidthDp = 58
        val titleMax = (widthDp - 28 - 30 - 9 - countWidthDp - 6 - 4).coerceAtLeast(40)
        bindText(
            root, R.id.widget_recent_title, context,
            context.getString(R.string.widget_recent_title),
            16f, WidgetWeight.EXTRABOLD, COLOR_INK, titleMax, letterSpacing = -0.012f,
        )
        bindCount(
            context, root, R.id.widget_recent_count, snapshot,
            countWidthDp = countWidthDp, sizeSp = 11f,
        )
        bindRecentRows(
            context = context,
            root = root,
            containerId = R.id.widget_rows,
            snapshot = snapshot,
            maxRows = maxRecentRows(heightDp),
            textMaxWidthDp = (widthDp - 28 - 30 - 9 - 4).coerceAtLeast(40),
            titleSp = 13.5f,
            previewSp = 10.5f,
            saltBase = 1200,
        )
        return root
    }

    // -------------------------------------------------------------------------
    // Resizable widget
    // -------------------------------------------------------------------------

    /**
     * One provider, three responsive shells:
     *  - single row (any width, < 150dp tall): navy quick-capture bar
     *  - medium / narrow: lime Today checklist card
     *  - large (wide and tall): white card with a lime Today block on top and
     *    the recent notes underneath
     */
    private fun resizable(
        context: Context,
        snapshot: WidgetSnapshot,
        widthDp: Int,
        heightDp: Int,
    ): RemoteViews {
        val root = RemoteViews(context.packageName, R.layout.widget_resizable)

        // One launcher row is roughly 100-115dp tall on most phones, so a
        // single-row resize lands here and switches to the quick-capture bar.
        if (heightDp < 150) {
            root.setViewVisibility(R.id.res_bar, View.VISIBLE)
            root.setViewVisibility(R.id.res_today, View.GONE)
            root.setViewVisibility(R.id.res_white, View.GONE)
            val active = snapshot.activeToday
            val completed = snapshot.completedToday
            val subtitle = when {
                !snapshot.signedIn -> context.getString(R.string.widget_quick_capture)
                active.isNotEmpty() -> active.first().text
                completed.isNotEmpty() -> context.getString(R.string.widget_all_done)
                else -> context.getString(R.string.widget_quick_capture)
            }
            val maxText = (widthDp - 82).coerceAtLeast(40)
            bindText(
                root, R.id.res_bar_title, context,
                context.getString(R.string.widget_new_note),
                15f, WidgetWeight.EXTRABOLD, COLOR_WHITE, maxText,
            )
            if (widthDp < 190) {
                root.setViewVisibility(R.id.res_bar_subtitle, View.GONE)
            } else {
                root.setViewVisibility(R.id.res_bar_subtitle, View.VISIBLE)
                bindText(
                    root, R.id.res_bar_subtitle, context, subtitle,
                    11f, WidgetWeight.MEDIUM, COLOR_SUBTITLE, maxText,
                )
            }
            root.setOnClickPendingIntent(
                R.id.res_bar,
                openIntent(context, MainActivity.ACTION_NEW_NOTE, null, 50),
            )
            root.setContentDescription(R.id.res_bar, context.getString(R.string.widget_new_note))
            return root
        }

        if (widthDp < 220 || heightDp < 210) {
            root.setViewVisibility(R.id.res_bar, View.GONE)
            root.setViewVisibility(R.id.res_today, View.VISIBLE)
            root.setViewVisibility(R.id.res_white, View.GONE)
            bindTodayCard(
                context = context,
                root = root,
                ids = RES_TODAY_IDS,
                snapshot = snapshot,
                cardWidthDp = widthDp,
                cardPaddingH = 14,
                headerArrowDp = 44,
                titleSp = 16.5f,
                dateSp = 9f,
                rowTextSp = 13f,
                softRows = false,
                circleDp = 26,
                gapDp = 9,
                rowPaddingH = 19,
                maxRows = ((heightDp - 66) / 49).coerceIn(1, 3),
                shortDate = widthDp < 210,
            )
            return root
        }

        // Large combined card: white surface, lime Today block, recent notes.
        root.setViewVisibility(R.id.res_bar, View.GONE)
        root.setViewVisibility(R.id.res_today, View.GONE)
        root.setViewVisibility(R.id.res_white, View.VISIBLE)

        val showRecent = snapshot.signedIn && snapshot.recent.isNotEmpty()
        val maxRecent = when {
            !showRecent -> 0
            heightDp >= 340 -> 3
            heightDp >= 280 -> 2
            else -> 1
        }
        val todayRows = ((heightDp - 128 - 40 * maxRecent) / 44).coerceIn(1, 3)
        bindTodayCard(
            context = context,
            root = root,
            ids = RES_WHITE_IDS,
            snapshot = snapshot,
            cardWidthDp = widthDp - 24,
            cardPaddingH = 12,
            headerArrowDp = 42,
            titleSp = 18.5f,
            dateSp = 9.5f,
            rowTextSp = 12.5f,
            softRows = true,
            circleDp = 24,
            gapDp = 9,
            rowPaddingH = 19,
            maxRows = todayRows,
        )

        root.setOnClickPendingIntent(
            R.id.res_white_recent_header,
            openIntent(context, MainActivity.ACTION_OPEN_HOME, null, 11),
        )
        root.setContentDescription(
            R.id.res_white_recent_header,
            context.getString(R.string.widget_open_recent),
        )
        val recentTitleMax = (widthDp - 24 - 26 - 8 - 58 - 4).coerceAtLeast(40)
        bindText(
            root, R.id.res_white_recent_title, context,
            context.getString(R.string.widget_recent_title),
            14f, WidgetWeight.EXTRABOLD, COLOR_INK, recentTitleMax, letterSpacing = -0.01f,
        )
        bindCount(
            context, root, R.id.res_white_recent_count, snapshot,
            countWidthDp = 58, sizeSp = 10.5f,
        )
        bindRecentRows(
            context = context,
            root = root,
            containerId = R.id.res_white_recent_rows,
            snapshot = snapshot,
            maxRows = maxRecent,
            textMaxWidthDp = (widthDp - 24 - 30 - 9 - 4).coerceAtLeast(40),
            titleSp = 13f,
            previewSp = 10f,
            saltBase = 1600,
        )
        return root
    }

    // -------------------------------------------------------------------------
    // Folders & recent notes widget (resizable)
    // -------------------------------------------------------------------------

    /**
     * One provider, three responsive shells:
     *  - single row (any width, < 150dp tall): navy bar opening Home, showing
     *    the folder names as a subtitle
     *  - narrow (width < 220dp): white list with folder rows first, then the
     *    remaining space filled with recent notes
     *  - large (wide and tall): white card with a header, folder chips (each
     *    opening its folder) and recent notes underneath
     */
    private fun foldersRecentWidget(
        context: Context,
        snapshot: WidgetSnapshot,
        widthDp: Int,
        heightDp: Int,
    ): RemoteViews {
        val root = RemoteViews(context.packageName, R.layout.widget_folders_resizable)
        val folders = if (snapshot.signedIn) snapshot.folders else emptyList()

        if (heightDp < 150) {
            root.setViewVisibility(R.id.folders_bar, View.VISIBLE)
            root.setViewVisibility(R.id.folders_narrow, View.GONE)
            root.setViewVisibility(R.id.folders_wide, View.GONE)
            root.setOnClickPendingIntent(
                R.id.folders_bar,
                openIntent(context, MainActivity.ACTION_OPEN_HOME, null, 2000),
            )
            root.setContentDescription(
                R.id.folders_bar,
                context.getString(R.string.widget_folders_title),
            )
            val maxText = (widthDp - 82).coerceAtLeast(40)
            bindText(
                root, R.id.folders_bar_title, context,
                context.getString(R.string.widget_folders_title),
                15f, WidgetWeight.EXTRABOLD, COLOR_WHITE, maxText,
            )
            if (widthDp < 190) {
                root.setViewVisibility(R.id.folders_bar_subtitle, View.GONE)
            } else {
                val subtitle = when {
                    !snapshot.signedIn -> context.getString(R.string.widget_signed_out)
                    folders.isNotEmpty() -> folders.joinToString(", ") {
                        it.name.ifBlank { context.getString(R.string.widget_untitled) }
                    }
                    else -> context.getString(R.string.widget_no_folders)
                }
                root.setViewVisibility(R.id.folders_bar_subtitle, View.VISIBLE)
                bindText(
                    root, R.id.folders_bar_subtitle, context, subtitle,
                    11f, WidgetWeight.MEDIUM, COLOR_SUBTITLE, maxText,
                )
            }
            return root
        }

        if (widthDp < 220) {
            root.setViewVisibility(R.id.folders_bar, View.GONE)
            root.setViewVisibility(R.id.folders_narrow, View.VISIBLE)
            root.setViewVisibility(R.id.folders_wide, View.GONE)

            root.setOnClickPendingIntent(
                R.id.folders_narrow_header,
                openIntent(context, MainActivity.ACTION_OPEN_HOME, null, 2001),
            )
            root.setContentDescription(
                R.id.folders_narrow_header,
                context.getString(R.string.widget_folders_title),
            )
            bindText(
                root, R.id.folders_narrow_title, context,
                context.getString(R.string.widget_folders_title),
                13.5f, WidgetWeight.EXTRABOLD, COLOR_INK,
                (widthDp - 24 - 26 - 8 - 4).coerceAtLeast(30),
                letterSpacing = -0.01f,
            )

            val container = R.id.folders_narrow_rows
            root.removeAllViews(container)
            val textMaxWidthDp = (widthDp - 24 - 30 - 9 - 4).coerceAtLeast(36)
            if (!snapshot.signedIn) {
                addEmptyRecentText(
                    context, root, container, 2060,
                    context.getString(R.string.widget_signed_out), textMaxWidthDp,
                )
                return root
            }

            var remaining = ((heightDp - 66) / 40).coerceIn(1, 6)
            // Folders come first, but leave room for at least one recent note
            // when both sections have something to show.
            val folderBudget = if (snapshot.recent.isNotEmpty()) {
                (remaining / 2).coerceAtLeast(1)
            } else {
                remaining
            }
            for ((index, folder) in folders.take(folderBudget).withIndex()) {
                if (remaining <= 0) break
                addFolderRow(context, root, container, folder, textMaxWidthDp, 2100 + index)
                remaining--
            }
            if (remaining > 0) {
                bindRecentRows(
                    context = context,
                    root = root,
                    containerId = container,
                    snapshot = snapshot,
                    maxRows = remaining,
                    textMaxWidthDp = textMaxWidthDp,
                    titleSp = 12.5f,
                    previewSp = 10f,
                    saltBase = 2200,
                    clear = false,
                )
            }
            return root
        }

        root.setViewVisibility(R.id.folders_bar, View.GONE)
        root.setViewVisibility(R.id.folders_narrow, View.GONE)
        root.setViewVisibility(R.id.folders_wide, View.VISIBLE)

        root.setOnClickPendingIntent(
            R.id.folders_wide_header,
            openIntent(context, MainActivity.ACTION_OPEN_HOME, null, 2002),
        )
        root.setContentDescription(
            R.id.folders_wide_header,
            context.getString(R.string.widget_folders_title),
        )
        bindText(
            root, R.id.folders_wide_title, context,
            context.getString(R.string.widget_folders_title),
            14.5f, WidgetWeight.EXTRABOLD, COLOR_INK,
            (widthDp - 24 - 28 - 8 - 44 - 4).coerceAtLeast(40),
            letterSpacing = -0.012f,
        )
        if (folders.isNotEmpty()) {
            val folderCount = folders.size
            val label = context.resources.getQuantityString(
                R.plurals.widget_folders_count, folderCount, folderCount,
            )
            bindText(
                root, R.id.folders_wide_count, context, label,
                10.5f, WidgetWeight.SEMIBOLD, COLOR_MUTED, 48,
            )
        } else {
            root.setViewVisibility(R.id.folders_wide_count, View.GONE)
        }

        val chipsContainer = R.id.folders_wide_chips
        root.removeAllViews(chipsContainer)
        if (!snapshot.signedIn) {
            addEmptyRecentText(
                context, root, chipsContainer, 2061,
                context.getString(R.string.widget_signed_out), widthDp - 36,
            )
            root.setViewVisibility(R.id.folders_wide_recent_label, View.GONE)
            root.removeAllViews(R.id.folders_wide_recent_rows)
            return root
        }
        if (folders.isEmpty()) {
            addEmptyRecentText(
                context, root, chipsContainer, 2062,
                context.getString(R.string.widget_no_folders), widthDp - 36,
            )
        } else {
            val available = (widthDp - 24).coerceAtLeast(80)
            val maxChips = (available / 84).coerceIn(2, 4)
            val showMore = folders.size > maxChips
            val folderChips = if (showMore) maxChips - 1 else minOf(folders.size, maxChips)
            // Each chip spends ~44dp on padding, icon and gap; the rest is
            // shared between the folder names.
            val chipTextMax = ((available - maxChips * 44) / maxChips).coerceIn(36, 96)
            for ((index, folder) in folders.take(folderChips).withIndex()) {
                val chip = RemoteViews(context.packageName, R.layout.widget_part_folder_chip)
                val name = folder.name.ifBlank { context.getString(R.string.widget_untitled) }
                bindText(
                    chip, R.id.chip_name, context, name,
                    11.5f, WidgetWeight.BOLD, COLOR_INK, chipTextMax,
                )
                chip.setContentDescription(R.id.chip_card, name)
                chip.setOnClickPendingIntent(
                    R.id.chip_card,
                    openIntent(
                        context, MainActivity.ACTION_OPEN_FOLDER, null, 2010 + index,
                        folderId = folder.id,
                    ),
                )
                root.addView(chipsContainer, chip)
            }
            if (showMore) {
                val more = folders.size - folderChips
                val chip = RemoteViews(context.packageName, R.layout.widget_part_folder_chip)
                chip.setViewVisibility(R.id.chip_icon, View.GONE)
                bindText(
                    chip, R.id.chip_name, context, "+$more",
                    11.5f, WidgetWeight.BOLD, COLOR_INK, chipTextMax,
                )
                chip.setContentDescription(R.id.chip_card, "+$more")
                chip.setOnClickPendingIntent(
                    R.id.chip_card,
                    openIntent(context, MainActivity.ACTION_OPEN_HOME, null, 2040),
                )
                root.addView(chipsContainer, chip)
            }
        }

        root.setOnClickPendingIntent(
            R.id.folders_wide_recent_label,
            openIntent(context, MainActivity.ACTION_OPEN_HOME, null, 2003),
        )
        root.setViewVisibility(R.id.folders_wide_recent_label, View.VISIBLE)
        bindText(
            root, R.id.folders_wide_recent_label, context,
            context.getString(R.string.widget_recent_title).uppercase(widgetLocale()),
            9.5f, WidgetWeight.BOLD, COLOR_MUTED, widthDp - 36,
            letterSpacing = 0.06f,
        )
        bindRecentRows(
            context = context,
            root = root,
            containerId = R.id.folders_wide_recent_rows,
            snapshot = snapshot,
            maxRows = ((heightDp - 24 - 85) / 38).coerceIn(1, 5),
            textMaxWidthDp = (widthDp - 24 - 30 - 9 - 4).coerceAtLeast(40),
            titleSp = 12.5f,
            previewSp = 10f,
            saltBase = 2200,
        )
        return root
    }

    private fun addFolderRow(
        context: Context,
        root: RemoteViews,
        containerId: Int,
        folder: FolderItem,
        textMaxWidthDp: Int,
        salt: Int,
    ) {
        val row = RemoteViews(context.packageName, R.layout.widget_part_folder_row)
        val name = folder.name.ifBlank { context.getString(R.string.widget_untitled) }
        bindText(
            row, R.id.row_title, context, name,
            12.5f, WidgetWeight.BOLD, COLOR_INK, textMaxWidthDp,
        )
        val countLabel = context.resources.getQuantityString(
            R.plurals.widget_notes_count, folder.count, folder.count,
        )
        bindText(
            row, R.id.row_preview, context, countLabel,
            10f, WidgetWeight.MEDIUM, COLOR_MUTED, textMaxWidthDp,
        )
        row.setContentDescription(R.id.row_card, "$name, $countLabel")
        row.setOnClickPendingIntent(
            R.id.row_card,
            openIntent(context, MainActivity.ACTION_OPEN_FOLDER, null, salt, folderId = folder.id),
        )
        root.addView(containerId, row)
    }

    // -------------------------------------------------------------------------
    // Today card (shared by Today widget, resizable Today shell, combined card)
    // -------------------------------------------------------------------------

    private fun bindTodayCard(
        context: Context,
        root: RemoteViews,
        ids: TodayIds,
        snapshot: WidgetSnapshot,
        cardWidthDp: Int,
        cardPaddingH: Int,
        headerArrowDp: Int,
        titleSp: Float,
        dateSp: Float,
        rowTextSp: Float,
        softRows: Boolean,
        circleDp: Int,
        gapDp: Int,
        rowPaddingH: Int,
        maxRows: Int,
        shortDate: Boolean = false,
    ) {
        val active = snapshot.activeToday
        val completed = snapshot.completedToday
        val hasCompleted = snapshot.signedIn && completed.isNotEmpty()
        val expanded = hasCompleted && NoteWidgetUpdater.isShowingCompleted(context)

        // Date + title (the title flips to "Completed" while revealed).
        val headerMax = (cardWidthDp - cardPaddingH * 2 - headerArrowDp - 6).coerceAtLeast(40)
        bindText(
            root, ids.date, context, dateLabel(shortDate),
            dateSp, WidgetWeight.BOLD, COLOR_DATE, headerMax, letterSpacing = 0.07f,
        )
        bindText(
            root, ids.title, context,
            context.getString(if (expanded) R.string.widget_completed_title else R.string.widget_today_title),
            titleSp, WidgetWeight.EXTRABOLD, COLOR_INK, headerMax, letterSpacing = -0.018f,
        )

        val openTarget = todayHeaderIntent(context, snapshot)
        root.setOnClickPendingIntent(ids.headerText, openTarget)
        root.setContentDescription(ids.headerText, context.getString(R.string.widget_open_today))

        // The arrow shows / hides completed items; with nothing completed it
        // keeps its original job and opens the checklist note.
        if (hasCompleted) {
            root.setOnClickPendingIntent(ids.arrow, toggleCompletedIntent(context))
            root.setImageViewResource(
                ids.arrowIcon,
                if (expanded) R.drawable.ic_widget_caret_up else R.drawable.ic_widget_caret_down,
            )
            root.setContentDescription(
                ids.arrow,
                context.getString(
                    if (expanded) R.string.widget_hide_completed else R.string.widget_show_completed,
                ),
            )
            root.setViewVisibility(ids.badge, View.VISIBLE)
            val count = completed.size
            val countText = if (count > 99) "99+" else count.toString()
            root.setImageViewBitmap(ids.badge, WidgetText.badge(context, countText))
            root.setContentDescription(
                ids.badge,
                context.resources.getQuantityString(R.plurals.widget_completed_count, count, count),
            )
        } else {
            root.setOnClickPendingIntent(ids.arrow, openTarget)
            root.setImageViewResource(ids.arrowIcon, R.drawable.ic_widget_arrow)
            root.setContentDescription(ids.arrow, context.getString(R.string.widget_open_today))
            root.setViewVisibility(ids.badge, View.GONE)
        }

        val rowTextMax = (cardWidthDp - cardPaddingH * 2 - rowPaddingH - circleDp - gapDp - 4)
            .coerceAtLeast(40)
        // Rows added by an earlier update stay in the host view, so clear them.
        root.removeAllViews(ids.rows)

        if (expanded) {
            for ((index, item) in completed.take(maxRows).withIndex()) {
                addChecklistRow(
                    context, root, ids.rows, ids.rowSaltBase, index, item,
                    checked = true, softRows = softRows, textSp = rowTextSp, textMaxDp = rowTextMax,
                )
            }
            return
        }

        if (active.isNotEmpty()) {
            for ((index, item) in active.take(maxRows).withIndex()) {
                addChecklistRow(
                    context, root, ids.rows, ids.rowSaltBase, index, item,
                    checked = false, softRows = softRows, textSp = rowTextSp, textMaxDp = rowTextMax,
                )
            }
            return
        }

        // Nothing open to show: one helper row explains what happens next.
        when {
            !snapshot.signedIn -> addHelperRow(
                context, root, ids.rows, softRows, rowTextSp, rowTextMax,
                label = context.getString(R.string.widget_signed_out),
                iconRes = R.drawable.ic_widget_plus,
                pending = openIntent(context, MainActivity.ACTION_OPEN_HOME, null, 20),
            )
            hasCompleted -> addHelperRow(
                context, root, ids.rows, softRows, rowTextSp, rowTextMax,
                label = context.getString(R.string.widget_all_done),
                iconRes = R.drawable.ic_widget_check_ink,
                pending = toggleCompletedIntent(context),
            )
            else -> addHelperRow(
                context, root, ids.rows, softRows, rowTextSp, rowTextMax,
                label = context.getString(R.string.widget_add_item),
                iconRes = R.drawable.ic_widget_plus,
                pending = if (snapshot.todayNoteId != null) {
                    openIntent(context, MainActivity.ACTION_OPEN_NOTE, snapshot.todayNoteId, 21)
                } else {
                    openIntent(context, MainActivity.ACTION_NEW_NOTE, null, 22)
                },
            )
        }
    }

    private fun addChecklistRow(
        context: Context,
        root: RemoteViews,
        containerId: Int,
        saltBase: Int,
        index: Int,
        item: TodayItem,
        checked: Boolean,
        softRows: Boolean,
        textSp: Float,
        textMaxDp: Int,
    ) {
        val row = RemoteViews(
            context.packageName,
            if (softRows) R.layout.widget_part_check_row_soft else R.layout.widget_part_check_row,
        )
        row.setViewVisibility(R.id.row_circle_checked, if (checked) View.VISIBLE else View.GONE)
        row.setViewVisibility(R.id.row_circle_empty, if (checked) View.GONE else View.VISIBLE)
        bindText(
            row, R.id.row_text, context, item.text,
            textSp, WidgetWeight.SEMIBOLD,
            if (checked) COLOR_DONE else COLOR_INK,
            textMaxDp,
            strikeThrough = checked,
        )
        row.setContentDescription(
            R.id.row_card,
            if (checked) context.getString(R.string.widget_completed_item, item.text) else item.text,
        )
        row.setOnClickPendingIntent(
            R.id.row_card,
            openIntent(context, MainActivity.ACTION_OPEN_NOTE, item.noteId, saltBase + index),
        )
        root.addView(containerId, row)
    }

    private fun addHelperRow(
        context: Context,
        root: RemoteViews,
        containerId: Int,
        softRows: Boolean,
        textSp: Float,
        textMaxDp: Int,
        label: String,
        iconRes: Int,
        pending: PendingIntent,
    ) {
        val row = RemoteViews(
            context.packageName,
            if (softRows) R.layout.widget_part_add_row_soft else R.layout.widget_part_add_row,
        )
        row.setImageViewResource(R.id.row_icon, iconRes)
        bindText(row, R.id.row_text, context, label, textSp, WidgetWeight.SEMIBOLD, COLOR_INK, textMaxDp)
        row.setContentDescription(R.id.row_card, label)
        row.setOnClickPendingIntent(R.id.row_card, pending)
        root.addView(containerId, row)
    }

    // -------------------------------------------------------------------------
    // Recent notes rows
    // -------------------------------------------------------------------------

    private fun bindRecentRows(
        context: Context,
        root: RemoteViews,
        containerId: Int,
        snapshot: WidgetSnapshot,
        maxRows: Int,
        textMaxWidthDp: Int,
        titleSp: Float,
        previewSp: Float,
        saltBase: Int,
        clear: Boolean = true,
    ) {
        if (clear) root.removeAllViews(containerId)
        if (!snapshot.signedIn) {
            addEmptyRecentText(
                context, root, containerId, saltBase,
                context.getString(R.string.widget_signed_out), textMaxWidthDp,
            )
            return
        }
        if (snapshot.recent.isEmpty() || maxRows <= 0) {
            addEmptyRecentText(
                context, root, containerId, saltBase + 1,
                context.getString(R.string.widget_no_notes), textMaxWidthDp,
            )
            return
        }
        for ((index, note) in snapshot.recent.take(maxRows).withIndex()) {
            val row = RemoteViews(context.packageName, R.layout.widget_part_recent_row)
            val title = note.title.ifBlank { context.getString(R.string.widget_untitled) }
            bindText(
                row, R.id.row_title, context, title,
                titleSp, WidgetWeight.BOLD, COLOR_INK, textMaxWidthDp,
            )
            if (note.preview.isBlank()) {
                row.setViewVisibility(R.id.row_preview, View.GONE)
            } else {
                row.setViewVisibility(R.id.row_preview, View.VISIBLE)
                bindText(
                    row, R.id.row_preview, context, note.preview,
                    previewSp, WidgetWeight.MEDIUM, COLOR_MUTED, textMaxWidthDp,
                )
            }
            row.setContentDescription(R.id.row_card, title)
            row.setOnClickPendingIntent(
                R.id.row_card,
                openIntent(context, MainActivity.ACTION_OPEN_NOTE, note.id, saltBase + 10 + index),
            )
            root.addView(containerId, row)
        }
    }

    private fun addEmptyRecentText(
        context: Context,
        root: RemoteViews,
        containerId: Int,
        salt: Int,
        label: String,
        textMaxWidthDp: Int,
    ) {
        val empty = RemoteViews(context.packageName, R.layout.widget_part_empty_text)
        bindText(
            empty, R.id.empty_text, context, label,
            12f, WidgetWeight.MEDIUM, COLOR_MUTED, textMaxWidthDp,
        )
        empty.setContentDescription(R.id.empty_text, label)
        empty.setOnClickPendingIntent(
            R.id.empty_text,
            openIntent(context, MainActivity.ACTION_OPEN_HOME, null, salt),
        )
        root.addView(containerId, empty)
    }

    // -------------------------------------------------------------------------
    // Text, counts and bar helpers
    // -------------------------------------------------------------------------

    private fun bindText(
        root: RemoteViews,
        viewId: Int,
        context: Context,
        text: String,
        sizeSp: Float,
        weight: WidgetWeight,
        color: Int,
        maxWidthDp: Int,
        letterSpacing: Float = 0f,
        strikeThrough: Boolean = false,
    ) {
        val density = context.resources.displayMetrics.density
        val maxWidthPx = (maxWidthDp.coerceAtLeast(8) * density).toInt()
        root.setImageViewBitmap(
            viewId,
            WidgetText.bitmap(context, text, sizeSp, weight, color, maxWidthPx, letterSpacing, strikeThrough),
        )
    }

    private fun bindCount(
        context: Context,
        root: RemoteViews,
        viewId: Int,
        snapshot: WidgetSnapshot,
        countWidthDp: Int,
        sizeSp: Float,
    ) {
        val count = snapshot.recent.size
        if (!snapshot.signedIn || count <= 0) {
            root.setViewVisibility(viewId, View.GONE)
            return
        }
        val label = context.resources.getQuantityString(R.plurals.widget_notes_count, count, count)
        bindText(root, viewId, context, label, sizeSp, WidgetWeight.SEMIBOLD, COLOR_MUTED, countWidthDp)
    }

    private fun bindBar(
        context: Context,
        root: RemoteViews,
        titleId: Int,
        subtitleId: Int,
        widthDp: Int,
    ) {
        val maxText = (widthDp - 82).coerceAtLeast(40)
        bindText(
            root, titleId, context, context.getString(R.string.widget_new_note),
            15f, WidgetWeight.EXTRABOLD, COLOR_WHITE, maxText,
        )
        bindText(
            root, subtitleId, context, context.getString(R.string.widget_quick_capture),
            11f, WidgetWeight.MEDIUM, COLOR_SUBTITLE, maxText,
        )
    }

    // -------------------------------------------------------------------------
    // Intents, locale and size helpers
    // -------------------------------------------------------------------------

    private fun todayHeaderIntent(context: Context, snapshot: WidgetSnapshot): PendingIntent {
        val noteId = snapshot.todayNoteId
        return if (snapshot.signedIn && noteId != null) {
            openIntent(context, MainActivity.ACTION_OPEN_NOTE, noteId, 24)
        } else {
            openIntent(context, MainActivity.ACTION_NEW_NOTE, null, 25)
        }
    }

    /** Flips the completed view on all Today-style widgets without opening the app. */
    private fun toggleCompletedIntent(context: Context): PendingIntent {
        val intent = Intent(context, TodayToggleReceiver::class.java).apply {
            action = TodayToggleReceiver.ACTION_TOGGLE_COMPLETED
        }
        return PendingIntent.getBroadcast(
            context,
            300,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun openIntent(
        context: Context,
        action: String,
        noteId: String?,
        salt: Int,
        folderId: String? = null,
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            this.action = "id.chrstbell.note.WIDGET_$action"
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(MainActivity.EXTRA_WIDGET_ACTION, action)
            if (noteId != null) putExtra(MainActivity.EXTRA_WIDGET_NOTE_ID, noteId)
            if (folderId != null) putExtra(MainActivity.EXTRA_WIDGET_FOLDER_ID, folderId)
        }
        // No data URI here: Flutter's embedding would treat intent data as a
        // deep-link route. Unique request codes (and actions) keep the
        // PendingIntents for different rows and actions apart.
        return PendingIntent.getActivity(
            context,
            salt,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun isIndonesian(): Boolean {
        val language = Locale.getDefault().language
        return language == "in" || language == "id"
    }

    private fun widgetLocale(): Locale =
        if (isIndonesian()) Locale("in", "ID") else Locale.ENGLISH

    /** Full date like "26 DECEMBER SATURDAY"; a short "26 DEC" when space is tight. */
    private fun dateLabel(short: Boolean = false): String {
        val locale = widgetLocale()
        return try {
            SimpleDateFormat(if (short) "d MMM" else "d MMMM EEEE", locale)
                .format(Date())
                .uppercase(locale)
        } catch (_: Exception) {
            ""
        }
    }

    private fun widthDp(options: Bundle?): Int {
        if (options == null) return DEFAULT_WIDTH_DP
        val portrait = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        val landscape = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
        val value = if (portrait > 0) portrait else landscape
        return if (value > 0) value else DEFAULT_WIDTH_DP
    }

    private fun heightDp(options: Bundle?): Int {
        if (options == null) return DEFAULT_HEIGHT_DP
        // In portrait the current height is reported as MAX_HEIGHT while
        // MIN_HEIGHT holds the landscape height; fall back gracefully.
        val portrait = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
        val landscape = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
        val value = if (portrait > 0) portrait else landscape
        return if (value > 0) value else DEFAULT_HEIGHT_DP
    }

    /** Fits as many 42dp checklist rows (+7dp gaps) as the Today card allows. */
    private fun maxTodayRows(height: Int): Int = ((height - 70) / 49).coerceIn(1, 4)

    /** Fits as many 40dp note rows as the Recent notes card allows. */
    private fun maxRecentRows(height: Int): Int = ((height - 53) / 40).coerceIn(1, 6)
}
