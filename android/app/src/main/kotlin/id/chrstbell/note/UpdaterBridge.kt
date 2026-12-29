package id.chrstbell.note

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Native half of the in-app updater: tells Flutter where to store downloaded
 * APKs and hands the finished file to Android's package installer through a
 * FileProvider URI.
 */
class UpdaterBridge(private val activity: Activity) :
    MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "updatesDir" -> {
                val dir = updatesDir()
                if (!dir.exists()) dir.mkdirs()
                result.success(dir.absolutePath)
            }
            "canInstall" -> result.success(canInstall())
            "openInstallSettings" -> result.success(openInstallSettings())
            "installApk" -> {
                val path = call.argument<String>("path")
                if (path.isNullOrBlank()) {
                    result.success("missing")
                } else {
                    result.success(installApk(path))
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun updatesDir(): File = File(activity.filesDir, UPDATES_DIR)

    private fun canInstall(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        return try {
            activity.packageManager.canRequestPackageInstalls()
        } catch (_: Exception) {
            false
        }
    }

    private fun openInstallSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${activity.packageName}"),
            ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun installApk(path: String): String {
        val file = File(path)
        val root = updatesDir().canonicalPath + File.separator
        val canonical = try {
            file.canonicalPath
        } catch (_: Exception) {
            return "missing"
        }
        if (!canonical.startsWith(root) || !file.exists() || file.length() < 1024L) {
            return "missing"
        }
        if (!canInstall()) return "permission"
        return try {
            val uri = FileProvider.getUriForFile(
                activity,
                "${activity.packageName}.updates",
                file,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, APK_MIME)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            "ok"
        } catch (_: Exception) {
            "error"
        }
    }

    private companion object {
        const val UPDATES_DIR = "updates"
        const val APK_MIME = "application/vnd.android.package-archive"
    }
}
