package id.chrstbell.note

import android.content.Intent
import android.os.Bundle
import id.chrstbell.note.widgets.NoteWidgetUpdater
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var dartReady = false
    private var pendingWidgetAction: Map<String, Any?>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            pendingWidgetAction = widgetActionFrom(intent)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidgets" -> {
                    val snapshot = call.argument<String>("snapshot")
                    if (snapshot != null) {
                        NoteWidgetUpdater.saveSnapshotAndUpdate(applicationContext, snapshot)
                    }
                    result.success(null)
                }
                "widgetsReady" -> {
                    dartReady = true
                    // Hand over the action that launched the app, if the user
                    // opened it by tapping a home-screen widget.
                    val action = pendingWidgetAction
                    pendingWidgetAction = null
                    result.success(action)
                }
                "consumeLocalWidgetEdits" -> {
                    result.success(
                        NoteWidgetUpdater.consumePendingLocalEdits(applicationContext),
                    )
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler(UpdaterBridge(this))
    }

    /**
     * Widget intents carry [EXTRA_WIDGET_ACTION] only and are handled by
     * [onNewIntent]/[onCreate]; they should never become Flutter deep links.
     */
    override fun shouldHandleDeeplinking(): Boolean = false

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = widgetActionFrom(intent) ?: return
        if (dartReady && channel != null) {
            channel?.invokeMethod("onWidgetAction", action)
        } else {
            pendingWidgetAction = action
        }
    }

    override fun onDestroy() {
        dartReady = false
        channel = null
        super.onDestroy()
    }

    private fun widgetActionFrom(intent: Intent?): Map<String, Any?>? {
        if (intent == null) return null
        val action = intent.getStringExtra(EXTRA_WIDGET_ACTION) ?: return null
        val noteId = intent.getStringExtra(EXTRA_WIDGET_NOTE_ID)
        val folderId = intent.getStringExtra(EXTRA_WIDGET_FOLDER_ID)
        // Consume the extras so a re-delivery of the same intent cannot repeat
        // the action.
        intent.removeExtra(EXTRA_WIDGET_ACTION)
        intent.removeExtra(EXTRA_WIDGET_NOTE_ID)
        intent.removeExtra(EXTRA_WIDGET_FOLDER_ID)
        return mapOf("action" to action, "noteId" to noteId, "folderId" to folderId)
    }

    companion object {
        const val CHANNEL = "id.chrstbell.note/widgets"
        const val UPDATER_CHANNEL = "id.chrstbell.note/updater"
        const val EXTRA_WIDGET_ACTION = "id.chrstbell.note.WIDGET_ACTION"
        const val EXTRA_WIDGET_NOTE_ID = "id.chrstbell.note.WIDGET_NOTE_ID"
        const val EXTRA_WIDGET_FOLDER_ID = "id.chrstbell.note.WIDGET_FOLDER_ID"
        const val ACTION_NEW_NOTE = "new_note"
        const val ACTION_OPEN_NOTE = "open_note"
        const val ACTION_OPEN_HOME = "open_home"
        const val ACTION_OPEN_FOLDER = "open_folder"
    }
}
