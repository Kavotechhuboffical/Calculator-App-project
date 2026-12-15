package com.getcalc.app

import android.app.*
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.*
import android.graphics.Color
import android.os.*
import android.text.InputType
import android.view.Gravity
import android.widget.*
import java.io.File
import java.security.MessageDigest

class LockService : Service() {
    companion object {
        var unlocked: String? = null
        fun start(c: Context) {
            val i = Intent(c, LockService::class.java)
            if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var current = ""

    private val poll = object : Runnable {
        override fun run() {
            check()
            handler.postDelayed(this, 400)
        }
    }

    private fun check() {
        if (!(getSystemService(POWER_SERVICE) as PowerManager).isInteractive) {
            unlocked = null
            current = ""
            return
        }
        val now = System.currentTimeMillis()
        val events = (getSystemService(USAGE_STATS_SERVICE) as UsageStatsManager).queryEvents(now - 2000, now)
        val e = UsageEvents.Event()
        var latest = current
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            if (e.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) latest = e.packageName
        }
        if (latest == current) return
        current = latest
        if (latest == packageName) return
        if (latest != unlocked) unlocked = null
        val locked = getSharedPreferences("lock", MODE_PRIVATE).getStringSet("apps", emptySet())!!
        if (latest in locked && latest != unlocked) {
            startActivity(Intent(this, LockActivity::class.java).putExtra("app", latest)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
        }
    }

    @Suppress("DEPRECATION")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java)
                .createNotificationChannel(NotificationChannel("lock", "App lock", NotificationManager.IMPORTANCE_MIN))
            Notification.Builder(this, "lock")
        } else Notification.Builder(this)
        startForeground(1, builder.setContentTitle("Calculator is running").setSmallIcon(android.R.drawable.ic_lock_lock).build())
        handler.removeCallbacks(poll)
        handler.post(poll)
        return START_STICKY
    }

    override fun onDestroy() = handler.removeCallbacks(poll)
    override fun onBind(intent: Intent?): IBinder? = null
}

class LockActivity : Activity() {
    private var wrong = 0

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        val cream = Color.parseColor("#F4F1EA")
        val input = EditText(this).apply {
            inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD
            hint = "PIN"
            gravity = Gravity.CENTER
            setTextColor(cream)
            setHintTextColor(Color.GRAY)
        }
        val button = Button(this).apply { text = "Unlock" }
        button.setOnClickListener {
            if (correct(input.text.toString())) {
                LockService.unlocked = intent.getStringExtra("app")
                finishAndRemoveTask()
            } else {
                input.setText("")
                input.error = "Wrong PIN"
                if (++wrong >= 5) {
                    button.isEnabled = false
                    button.postDelayed({ button.isEnabled = true; wrong = 0 }, 30000)
                }
            }
        }
        setContentView(LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(80, 80, 80, 80)
            setBackgroundColor(Color.parseColor("#0D2D42"))
            addView(TextView(context).apply {
                text = "Enter your PIN"
                textSize = 20f
                gravity = Gravity.CENTER
                setTextColor(cream)
            })
            addView(input)
            addView(button)
        })
    }

    // Same file and hash that the Flutter vault writes.
    private fun correct(pin: String): Boolean {
        val parts = File(getDir("flutter", MODE_PRIVATE), "key").takeIf { it.exists() }?.readText()?.split(":") ?: return false
        val hash = MessageDigest.getInstance("SHA-256").digest("${parts[0]}:$pin".toByteArray())
            .joinToString("") { "%02x".format(it) }
        return hash == parts[1]
    }

    // Back goes to the home screen, never into the locked app.
    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        startActivity(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        finishAndRemoveTask()
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        val apps = context.getSharedPreferences("lock", Context.MODE_PRIVATE).getStringSet("apps", emptySet())!!
        if (apps.isNotEmpty()) LockService.start(context)
    }
}
