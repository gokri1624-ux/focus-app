import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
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
                        result.success(true)
                    }
                    "enabled" -> {
                        val s = Settings.Secure.getString(
                            contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
                        ) ?: ""
                        val cn = android.content.ComponentName(this, BlockerService::class.java)
                        val a = cn.flattenToString()
                        val b = cn.flattenToShortString()
                        result.success(s.split(':').any { it.equals(a, true) || it.equals(b, true) })
                    }
                    "openSettings" -> {
                        val i = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(i)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

class BlockerService : AccessibilityService() {
    private var overlay: View? = null
    private var listener: SharedPreferences.OnSharedPreferenceChangeListener? = null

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

    override fun onServiceConnected() {
        super.onServiceConnected()
        val p = getSharedPreferences("focus_block", Context.MODE_PRIVATE)
        val l = SharedPreferences.OnSharedPreferenceChangeListener { sp, key ->
            if (key == "active" && !sp.getBoolean("active", false)) hide()
        }
        listener = l
        p.registerOnSharedPreferenceChangeListener(l)
    }

    override fun onInterrupt() {}

    override fun onUnbind(intent: Intent?): Boolean {
        hide()
        return super.onUnbind(intent)
    }

    override fun onAccessibilityEvent(e: AccessibilityEvent?) {
        if (e == null || e.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = e.packageName?.toString() ?: return
        if (pkg == packageName || pkg == "com.android.systemui") return
        val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        if (imm.enabledInputMethodList.any { it.packageName == pkg }) return
        val p = getSharedPreferences("focus_block", Context.MODE_PRIVATE)
        val active = p.getBoolean("active", false)
        val blocked = p.getStringSet("blocked", emptySet()) ?: emptySet()
        if (active && blocked.contains(pkg)) show(pkg) else hide()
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
        root.addView(tv("“" + quotes.random() + "”", 17f, 0xFFD5DAF0.toInt(), italic = true), qp)

        val btn = tv("Back to studying", 15f, 0xFF0A0D18.toInt(), bold = true)
        btn.setPadding(dp(40), dp(16), dp(40), dp(16))
        val btnBg = GradientDrawable()
        btnBg.cornerRadius = dp(30).toFloat()
        btnBg.setColor(0xFFEDF0FB.toInt())
        btn.background = btnBg
        btn.setOnClickListener {
            hide()
            performGlobalAction(GLOBAL_ACTION_HOME)
        }
        val bp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT
        )
        bp.topMargin = dp(40)
        root.addView(btn, bp)

        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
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
