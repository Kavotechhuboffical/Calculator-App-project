package com.getcalc.app

import android.app.AppOpsManager
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "applock").setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences("lock", MODE_PRIVATE)
            when (call.method) {
                "status" -> result.success(mapOf("usage" to usageAllowed(), "overlay" to Settings.canDrawOverlays(this)))
                "apps" -> Thread {
                    val list = apps()
                    runOnUiThread { result.success(list) }
                }.start()
                "locked" -> result.success(prefs.getStringSet("apps", emptySet())!!.toList())
                "setLocked" -> {
                    val set = (call.arguments as List<*>).map { it as String }.toSet()
                    prefs.edit().putStringSet("apps", set).apply()
                    if (set.isEmpty()) stopService(Intent(this, LockService::class.java)) else LockService.start(this)
                    result.success(null)
                }
                "openUsage" -> { startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)); result.success(null) }
                "openOverlay" -> {
                    startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun usageAllowed(): Boolean {
        val ops = getSystemService(APP_OPS_SERVICE) as AppOpsManager
        val op = AppOpsManager.OPSTR_GET_USAGE_STATS
        val mode = if (Build.VERSION.SDK_INT >= 29) ops.unsafeCheckOpNoThrow(op, Process.myUid(), packageName)
        else ops.checkOpNoThrow(op, Process.myUid(), packageName)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    @Suppress("DEPRECATION")
    private fun apps(): List<Map<String, Any>> {
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return packageManager.queryIntentActivities(launcher, 0)
            .filter { it.activityInfo.packageName != packageName }
            .distinctBy { it.activityInfo.packageName }
            .map {
                val bmp = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
                val icon = it.loadIcon(packageManager)
                icon.setBounds(0, 0, 96, 96)
                icon.draw(Canvas(bmp))
                val out = ByteArrayOutputStream()
                bmp.compress(Bitmap.CompressFormat.PNG, 100, out)
                mapOf("id" to it.activityInfo.packageName, "name" to it.loadLabel(packageManager).toString(), "icon" to out.toByteArray())
            }
            .sortedBy { (it["name"] as String).lowercase() }
    }
}
