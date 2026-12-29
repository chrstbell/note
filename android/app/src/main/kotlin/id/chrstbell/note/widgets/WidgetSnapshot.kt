package id.chrstbell.note.widgets

import org.json.JSONObject

data class TodayItem(val noteId: String, val text: String, val checked: Boolean)

data class RecentNote(val id: String, val title: String, val preview: String)

data class FolderItem(val id: String, val name: String, val count: Int)

/**
 * Small JSON snapshot pushed by Flutter (see lib/services/home_widget_service.dart).
 * It mirrors Home: [today] holds standalone checklist items and [recent] holds
 * standalone notes. Folder notes are never included in [recent], but the
 * folders themselves (with their note counts) travel in [folders] for the
 * Folders & recent notes widget.
 *
 * [today] lists the still-open items first and the completed (checked) ones
 * after them. Completed items are never deleted or dropped: the widgets hide
 * them behind the Today card's arrow until the user asks to see them.
 */
data class WidgetSnapshot(
    val signedIn: Boolean,
    val todayNoteId: String?,
    val today: List<TodayItem>,
    val recent: List<RecentNote>,
    val folders: List<FolderItem>,
) {
    /** Open (unchecked) Today items, in their stored order. */
    val activeToday: List<TodayItem> get() = today.filter { !it.checked }

    /** Completed (checked) Today items, in their stored order. */
    val completedToday: List<TodayItem> get() = today.filter { it.checked }

    companion object {
        val EMPTY = WidgetSnapshot(false, null, emptyList(), emptyList(), emptyList())

        fun parse(raw: String?): WidgetSnapshot {
            if (raw.isNullOrBlank()) return EMPTY
            return try {
                val json = JSONObject(raw)

                val today = ArrayList<TodayItem>()
                json.optJSONArray("today")?.let { array ->
                    for (i in 0 until array.length()) {
                        val item = array.optJSONObject(i) ?: continue
                        val text = item.optString("text").trim()
                        val noteId = item.optString("noteId")
                        if (text.isNotEmpty() && noteId.isNotEmpty()) {
                            today.add(
                                TodayItem(
                                    noteId = noteId,
                                    text = text,
                                    checked = item.optBoolean("checked", false),
                                ),
                            )
                        }
                    }
                }

                val recent = ArrayList<RecentNote>()
                json.optJSONArray("recent")?.let { array ->
                    for (i in 0 until array.length()) {
                        val item = array.optJSONObject(i) ?: continue
                        val id = item.optString("id")
                        if (id.isNotEmpty()) {
                            recent.add(
                                RecentNote(
                                    id = id,
                                    title = item.optString("title").trim(),
                                    preview = item.optString("preview").trim(),
                                ),
                            )
                        }
                    }
                }

                val folders = ArrayList<FolderItem>()
                json.optJSONArray("folders")?.let { array ->
                    for (i in 0 until array.length()) {
                        val item = array.optJSONObject(i) ?: continue
                        val id = item.optString("id")
                        if (id.isNotEmpty()) {
                            folders.add(
                                FolderItem(
                                    id = id,
                                    name = item.optString("name").trim(),
                                    count = item.optInt("count", 0).coerceAtLeast(0),
                                ),
                            )
                        }
                    }
                }

                val todayNoteId = if (json.isNull("todayNoteId")) {
                    null
                } else {
                    json.optString("todayNoteId").ifBlank { null }
                }

                WidgetSnapshot(
                    signedIn = json.optBoolean("signedIn", false),
                    todayNoteId = todayNoteId,
                    today = today,
                    recent = recent,
                    folders = folders,
                )
            } catch (_: Exception) {
                EMPTY
            }
        }
    }
}
