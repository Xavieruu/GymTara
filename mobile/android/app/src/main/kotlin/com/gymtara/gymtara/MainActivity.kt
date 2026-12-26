package com.gymtara.gymtara

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val createExport = 5421
    private var pending: Pair<String, MethodChannel.Result>? = null

    private var permission: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (requestCode != 8242) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
            return
        }
        permission?.success(ExpiryReceiver.allowed(this))
        permission = null
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        // Android cancels alarms on force-stop while preserving preferences.
        ExpiryReceiver.restore(this)
        MethodChannel(engine.dartExecutor.binaryMessenger, "gymtara/expiry")
            .setMethodCallHandler { call, reply ->
                when (call.method) {
                    "permission" -> if (android.os.Build.VERSION.SDK_INT >= 33 && !ExpiryReceiver.allowed(this)) {
                        if (permission != null) reply.success(false)
                        else {
                            permission = reply
                            requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 8242)
                        }
                    } else reply.success(ExpiryReceiver.allowed(this))
                    "settings" -> {
                        val details = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            android.net.Uri.fromParts("package", packageName, null))
                        val notifications = if (android.os.Build.VERSION.SDK_INT >= 26) {
                            Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, packageName)
                        } else details
                        reply.success(runCatching { startActivity(notifications) }
                            .recoverCatching { startActivity(details) }.isSuccess)
                    }
                    "clear" -> {
                        ExpiryReceiver.clear(this)
                        reply.success(false)
                    }
                    "sync" -> reply.success(ExpiryReceiver.sync(this,
                        requireNotNull(call.argument<String>("member")),
                        call.argument<Number>("expiry")?.toLong() ?: 0L,
                        call.argument<Boolean>("enable") == true))
                    else -> reply.notImplemented()
                }
            }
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
