import android.app.AppOpsManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Process
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "focus/blocker")
            .setMethodCallHandler { call, result ->
                val p = getSharedPreferences("focus_block", Context.MODE_PRIVATE)
                when (call.method) {
                    "apps" -> {
                        val i = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
                        val list = packageManager.queryIntentActivities(i, 0)
                            .filter { it.activityInfo.packageName != packageName }
                            .map {
                                mapOf(
                                    "pkg" to it.activityInfo.packageName,
                                    "name" to it.loadLabel(packageManager).toString()
                                )
                            }
                            .distinctBy { it["pkg"] }
                            .sortedBy { (it["name"] ?: "").lowercase() }
                        result.success(list)
                    }
                    "configure" -> {
                        val blocked = (call.argument<List<String>>("blocked") ?: emptyList()).toSet()
                        val accent = call.argument<Number>("accent")?.toInt() ?: 0xFF7189FF.toInt()
                        p.edit().putStringSet("blocked", blocked).putInt("accent", accent).apply()
                        result.success(true)
                    }
                    "active" -> {
                        val on = call.argument<Boolean>("on") ?: false
                        val subject = call.argument<String>("subject") ?: ""
                        p.edit().putString("subject", subject).putBoolean("active", on).apply()
                        val svc = Intent(this, WatchService::class.java)
                        try {
                            if (on) {
                                if (Build.VERSION.SDK_INT >= 26) startForegroundService(svc) else startService(svc)
                            } else {
                                stopService(svc)
                            }
                        } catch (ex: Exception) {
                        }
                        result.success(true)
                    }
                    "perms" -> {
                        val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
                        val usage = ops.checkOpNoThrow(
                            AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName
                        ) == AppOpsManager.MODE_ALLOWED
                        val overlay = Settings.canDrawOverlays(this)
                        result.success(mapOf("usage" to usage, "overlay" to overlay))
                    }
                    "openUsage" -> {
                        val i = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(i)
                        result.success(true)
                    }
                    "openOverlay" -> {
                        val i = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(i)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

class WatchService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var overlay: View? = null
    private var current: String? = null
    private var lastPoll = 0L
    private var dismissedUntil = 0L

    private val quotes = listOf(
        "Future you is already grateful for this hour.",
        "Discipline is choosing what you want most over what you want now.",
        "Every hour you study now is a patient you will help later.",
        "Small sessions, done daily, beat heroic cramming.",
        "The scroll will still be there. This hour will not.",
        "You did not come this far to only come this far.",
        "Focus now. Rest properly later.",
        "Your future patients are counting on today's effort.",
        "Distraction is a loan from tomorrow. Do not take it.",
        "Progress is quiet. Keep going.",
        "Ten more minutes. You can do ten more minutes.",
        "Be the doctor you would trust with your own family.",
        "Consistency beats intensity.",
        "Boredom is the doorway to deep work. Stay.",
        "A great rank is built from hours exactly like this one."
    )

    private val tick = object : Runnable {
        override fun run() {
            poll()
            handler.postDelayed(this, 700)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val p = getSharedPreferences("focus_block", Context.MODE_PRIVATE)
        if (!p.getBoolean("active", false)) {
            stopSelf()
            return START_NOT_STICKY
        }
        try {
            startFg()
        } catch (ex: Exception) {
            stopSelf()
            return START_NOT_STICKY
        }
        lastPoll = System.currentTimeMillis() - 3000
        handler.removeCallbacks(tick)
        handler.post(tick)
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        hide()
        super.onDestroy()
    }

    private fun startFg() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel("focus_shield", "Shield", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "focus_shield")
        else Notification.Builder(this)
        val n = b.setContentTitle("Shield is on")
            .setContentText("Your chosen apps are covered while you study")
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(2, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(2, n)
        }
    }

    private fun isSystemOrIme(pkg: String): Boolean {
        if (pkg == "com.android.systemui") return true
        val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        return imm.enabledInputMethodList.any { it.packageName == pkg }
    }

    private fun poll() {
        val p = getSharedPreferences("focus_block", Context.MODE_PRIVATE)
        if (!p.getBoolean("active", false)) {
            hide()
            stopSelf()
            return
        }
        val now = System.currentTimeMillis()
        try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val ev = usm.queryEvents(lastPoll - 1000, now)
            val e = UsageEvents.Event()
            while (ev.hasNextEvent()) {
                ev.getNextEvent(e)
                if (e.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                    current = e.packageName
                } else if (e.eventType == UsageEvents.Event.MOVE_TO_BACKGROUND && e.packageName == current) {
                    current = null
                }
            }
        } catch (ex: Exception) {
        }
        lastPoll = now
        val pkg = current
        val blocked = p.getStringSet("blocked", emptySet()) ?: emptySet()
        if (pkg == null || pkg == packageName) {
            hide()
        } else if (blocked.contains(pkg)) {
            if (now >= dismissedUntil) show(pkg)
        } else if (!isSystemOrIme(pkg)) {
            hide()
        }
    }

    private fun goHome() {
        val i = Intent(Intent.ACTION_MAIN)
        i.addCategory(Intent.CATEGORY_HOME)
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(i)
        } catch (ex: Exception) {
        }
    }

    private fun show(pkg: String) {
        if (overlay != null) return
        val p = getSharedPreferences("focus_block", Context.MODE_PRIVATE)
        val accent = p.getInt("accent", 0xFF7189FF.toInt())
        val subject = p.getString("subject", "") ?: ""
        val label = try {
            packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
        } catch (ex: Exception) {
            pkg
        }
        val d = resources.displayMetrics.density
        fun dp(v: Int) = (v * d).toInt()

        fun tv(t: String, sp: Float, color: Int, bold: Boolean = false, italic: Boolean = false): TextView {
            val v = TextView(this)
            v.text = t
            v.setTextSize(TypedValue.COMPLEX_UNIT_SP, sp)
            v.setTextColor(color)
            v.gravity = Gravity.CENTER
            val style = if (bold && italic) Typeface.BOLD_ITALIC
            else if (bold) Typeface.BOLD
            else if (italic) Typeface.ITALIC
            else Typeface.NORMAL
            v.setTypeface(null, style)
            return v
        }

        val root = LinearLayout(this)
        root.orientation = LinearLayout.VERTICAL
        root.gravity = Gravity.CENTER
        root.setBackgroundColor(0xFF0A0D18.toInt())
        root.setPadding(dp(36), dp(36), dp(36), dp(36))
        root.isClickable = true

        val halo = FrameLayout(this)
        val haloBg = GradientDrawable()
        haloBg.shape = GradientDrawable.OVAL
        haloBg.setColor((accent and 0x00FFFFFF) or 0x33000000)
        halo.background = haloBg
        val core = View(this)
        val coreBg = GradientDrawable()
        coreBg.shape = GradientDrawable.OVAL
        coreBg.setColor(accent)
        core.background = coreBg
        halo.addView(core, FrameLayout.LayoutParams(dp(80), dp(80), Gravity.CENTER))
        root.addView(halo, LinearLayout.LayoutParams(dp(180), dp(180)))

        val wrap = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT
        )

        val title = tv("Stay with it", 30f, 0xFFEDF0FB.toInt())
        val tp = LinearLayout.LayoutParams(wrap)
        tp.topMargin = dp(32)
        root.addView(title, tp)

        val sub = if (subject.isEmpty()) "$label is shielded while you study."
        else "$label is shielded while you study $subject."
        val sp2 = LinearLayout.LayoutParams(wrap)
        sp2.topMargin = dp(10)
        root.addView(tv(sub, 14f, 0xFF8590A8.toInt()), sp2)

        val qp = LinearLayout.LayoutParams(wrap)
        qp.topMargin = dp(26)
        root.addView(tv("\u201C" + quotes.random() + "\u201D", 17f, 0xFFD5DAF0.toInt(), italic = true), qp)

        val btn = tv("Back to studying", 15f, 0xFF0A0D18.toInt(), bold = true)
        btn.setPadding(dp(40), dp(16), dp(40), dp(16))
        val btnBg = GradientDrawable()
        btnBg.cornerRadius = dp(30).toFloat()
        btnBg.setColor(0xFFEDF0FB.toInt())
        btn.background = btnBg
        btn.setOnClickListener {
            dismissedUntil = System.currentTimeMillis() + 1500
            hide()
            goHome()
        }
        val bp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT
        )
        bp.topMargin = dp(40)
        root.addView(btn, bp)

        val type = if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else WindowManager.LayoutParams.TYPE_PHONE
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )
        try {
            (getSystemService(Context.WINDOW_SERVICE) as WindowManager).addView(root, lp)
            overlay = root
        } catch (ex: Exception) {
        }
    }

    private fun hide() {
        val o = overlay ?: return
        try {
            (getSystemService(Context.WINDOW_SERVICE) as WindowManager).removeView(o)
        } catch (ex: Exception) {
        }
        overlay = null
    }
}
