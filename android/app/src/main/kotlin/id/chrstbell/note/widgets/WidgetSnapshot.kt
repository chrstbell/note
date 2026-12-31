package id.chrstbell.note.widgets

import org.json.JSONArray
import org.json.JSONObject

data class TodayItem(
    val id: String,
    val noteId: String,
    val text: String,
    val checked: Boolean,
)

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

    /**
     * Flips the checked state of [itemId] and keeps the snapshot invariant
     * (open items first, completed items after them). Returns null when the
     * item is not part of this snapshot.
     */
    fun toggleToday(itemId: String): WidgetSnapshot? {
        if (itemId.isEmpty() || today.none { it.id == itemId }) return null
        val updated = today.map { item ->
            if (item.id == itemId) item.copy(checked = !item.checked) else item
        }
        val reordered = updated.filter { !it.checked } + updated.filter { it.checked }
        return copy(today = reordered)
    }

    fun toJson(): String {
        val root = JSONObject()
        root.put("signedIn", signedIn)
        if (todayNoteId == null) root.put("todayNoteId", JSONObject.NULL) else root.put("todayNoteId", todayNoteId)
        root.put(
            "today",
            JSONArray().apply {
                for (item in today) {
                    put(
                        JSONObject().apply {
                            put("id", item.id)
                            put("noteId", item.noteId)
                            put("text", item.text)
                            put("checked", item.checked)
                        },
                    )
                }
            },
        )
        root.put(
            "recent",
            JSONArray().apply {
                for (note in recent) {
                    put(
                        JSONObject().apply {
                            put("id", note.id)
                            put("title", note.title)
                            put("preview", note.preview)
                        },
                    )
                }
            },
        )
        root.put(
            "folders",
            JSONArray().apply {
                for (folder in folders) {
                    put(
                        JSONObject().apply {
                            put("id", folder.id)
                            put("name", folder.name)
                            put("count", folder.count)
                        },
                    )
                }
            },
        )
        return root.toString()
    }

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
                                    id = item.optString("id"),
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
