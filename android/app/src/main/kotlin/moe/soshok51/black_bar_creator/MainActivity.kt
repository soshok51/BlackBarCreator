package moe.soshok51.black_bar_creator

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val videoRequest = 4813
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "blackbar/appearance")
            .setMethodCallHandler { call, result ->
                if (call.method != "accent") {
                    result.notImplemented()
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    result.success(runCatching { getColor(android.R.color.system_accent1_600) }.getOrNull())
                } else {
                    result.success(null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "blackbar/video")
            .setMethodCallHandler { call, result ->
                when {
                    call.method != "pick" -> result.notImplemented()
                    pending != null -> result.error("busy", "Picker is open", null)
                    else -> {
                        pending = result
                        try {
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
                                .addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("video/*")
                            startActivityForResult(intent, videoRequest)
                        } catch (e: Exception) {
                            pending = null
                            result.error("picker", e.message, null)
                        }
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != videoRequest) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val callback = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            callback.success(null)
            return
        }
        // Keep the content URI. FFmpegKit can open it without a byte array or a full copy.
        Thread {
            val info = runCatching {
                contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)
                    ?.use { if (it.moveToFirst()) Pair(it.getString(0), it.getString(1)) else null }
            }.getOrNull()
            runOnUiThread { callback.success(listOf(uri.toString(), info?.first ?: "video", info?.second ?: "")) }
        }.start()
    }
}
