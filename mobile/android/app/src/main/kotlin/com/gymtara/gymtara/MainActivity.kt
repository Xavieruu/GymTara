package com.gymtara.gymtara

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val createExport = 5421
    private var pending: Pair<String, MethodChannel.Result>? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "gymtara/export")
            .setMethodCallHandler { call, reply ->
                val data = call.arguments as? String
                if (call.method != "save" || data == null) {
                    reply.notImplemented()
                } else if (pending != null) {
                    reply.error("busy", "Already saving", null)
                } else {
                    pending = data to reply
                    try {
                        startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, "GymTara.json")
                        }, createExport)
                    } catch (_: Exception) {
                        pending = null
                        reply.error("picker", "Cannot choose a file", null)
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != createExport) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val (json, reply) = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            reply.success(false)
            return
        }
        Thread {
            try {
                require(uri.scheme == "content")
                requireNotNull(contentResolver.openOutputStream(uri)).use {
                    it.write(json.toByteArray(Charsets.UTF_8))
                }
                runOnUiThread { reply.success(true) }
            } catch (_: Exception) {
                runOnUiThread { reply.error("write", "Cannot save file", null) }
            }
        }.start()
    }
}
