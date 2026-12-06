package com.alphavpn.app

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.graphics.Typeface
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.text.InputType
import android.view.Gravity
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.Spinner
import android.widget.TextView
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

class MainActivity : Activity() {

    private val ui = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()
    private lateinit var prefs: SharedPreferences
    private lateinit var root: LinearLayout

    private var servers: List<Server> = emptyList()
    private var pendingConfig: String? = null

    private var statusView: TextView? = null
    private var infoView: TextView? = null
    private var errorView: TextView? = null
    private var spinner: Spinner? = null
    private var connectBtn: Button? = null

    private val bg = Color.parseColor("#0B0F0D")
    private val accent = Color.parseColor("#3DDC84")
    private val dim = Color.parseColor("#93A79C")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        CrashLog.init(this)
        val prevCrash = CrashLog.readCrash()
        val lastStep = CrashLog.last()
        CrashLog.clear()
        if (prevCrash != null || (lastStep != "-" && lastStep != "ok")) {
            android.app.AlertDialog.Builder(this)
                .setTitle("Прошлый запуск упал")
                .setMessage("step=$lastStep\n\n" + (prevCrash ?: "(native-краш: java-стека нет, смотри step)"))
                .setPositiveButton("OK", null).show()
        }
        prefs = getSharedPreferences("alphavpn", Context.MODE_PRIVATE)
        window.statusBarColor = bg
        window.navigationBarColor = bg
        root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(bg)
            setPadding(dp(22), dp(48), dp(22), dp(24))
        }
        setContentView(root)
        if (prefs.getString("token", null) == null) showLogin() else showMain()
    }

    override fun onResume() {
        super.onResume()
        AlphaVpnService.listener = { running, err -> render(running, err) }
        render(AlphaVpnService.running, null)
    }

    override fun onPause() {
        AlphaVpnService.listener = null
        super.onPause()
    }

    private fun showLogin() {
        root.removeAllViews()
        statusView = null; connectBtn = null; spinner = null; infoView = null
        root.addView(title("ALPHAVPN"))
        root.addView(label("Войдите тем же email и паролем, что и на сайте"))
        val email = field("Email", InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS or InputType.TYPE_CLASS_TEXT)
        val pass = field("Пароль", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD)
        root.addView(email); root.addView(pass)
        val err = label("").apply { setTextColor(Color.parseColor("#FF4D5E")) }
        errorView = err
        root.addView(err)
        val btn = button("Войти")
        root.addView(btn)
        btn.setOnClickListener {
            val e = email.text.toString().trim()
            val p = pass.text.toString()
            if (e.isEmpty() || p.isEmpty()) { err.text = "Введите email и пароль"; return@setOnClickListener }
            btn.isEnabled = false; btn.text = "Вход…"; err.text = ""
            io.execute {
                try {
                    val token = Api.login(e, p)
                    prefs.edit().putString("token", token).apply()
                    ui.post { showMain() }
                } catch (ex: Exception) {
                    ui.post { err.text = ex.message ?: "Ошибка"; btn.isEnabled = true; btn.text = "Войти" }
                }
            }
        }
    }

    private fun showMain() {
        root.removeAllViews()
        root.addView(title("ALPHAVPN"))
        statusView = label("Не подключено").apply { textSize = 18f; setTextColor(Color.WHITE) }
        root.addView(statusView)
        infoView = label("Загрузка подписки…")
        root.addView(infoView)
        errorView = label("").apply { setTextColor(Color.parseColor("#FF4D5E")) }
        root.addView(errorView)
        spinner = Spinner(this)
        root.addView(spinner, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(52)).apply { topMargin = dp(18) })
        connectBtn = button("Подключить").apply { isEnabled = false }
        root.addView(connectBtn)
        connectBtn!!.setOnClickListener { toggle() }
        val refresh = button("Обновить подписку", secondary = true)
        refresh.setOnClickListener { loadSubscription() }
        root.addView(refresh)
        val logout = button("Выйти", secondary = true)
        logout.setOnClickListener { logout() }
        root.addView(logout)
        render(AlphaVpnService.running, null)
        loadSubscription()
    }

    private fun loadSubscription() {
        val token = prefs.getString("token", null) ?: return showLogin()
        infoView?.text = "Загрузка подписки…"
        errorView?.text = ""
        io.execute {
            try {
                val url = Api.subscriptionUrl(token)
                val sub = Api.fetchSubscription(url, deviceHeaders())
                ui.post {
                    servers = sub.servers
                    spinner?.adapter = ArrayAdapter(this, android.R.layout.simple_spinner_dropdown_item, servers.map { it.name })
                    val saved = prefs.getInt("server", 0)
                    if (saved in servers.indices) spinner?.setSelection(saved)
                    infoView?.text = describe(sub)
                    connectBtn?.isEnabled = true
                }
            } catch (ex: Exception) {
                ui.post {
                    if (ex.message == "SESSION") { logout(); return@post }
                    infoView?.text = ""
                    errorView?.text = ex.message ?: "Ошибка загрузки"
                }
            }
        }
    }

    private fun toggle() {
        if (AlphaVpnService.running) {
            startService(Intent(this, AlphaVpnService::class.java).setAction(AlphaVpnService.ACTION_STOP))
            return
        }
        val idx = spinner?.selectedItemPosition ?: 0
        val server = servers.getOrNull(idx) ?: return
        prefs.edit().putInt("server", idx).apply()
        pendingConfig = try { XrayConfig.build(server.link) } catch (ex: Exception) {
            errorView?.text = ex.message; return
        }
        errorView?.text = ""
        val prep = VpnService.prepare(this)
        if (prep != null) startActivityForResult(prep, REQ_VPN) else startVpn()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_VPN && resultCode == RESULT_OK) startVpn()
    }

    private fun startVpn() {
        val cfg = pendingConfig ?: return
        statusView?.text = "Подключение…"
        try {
            startService(
                Intent(this, AlphaVpnService::class.java)
                    .setAction(AlphaVpnService.ACTION_START)
                    .putExtra(AlphaVpnService.EXTRA_CONFIG, cfg)
            )
        } catch (e: Throwable) {
            errorView?.text = "Не удалось запустить сервис: ${e.message}"
        }
    }

    private fun logout() {
        startService(Intent(this, AlphaVpnService::class.java).setAction(AlphaVpnService.ACTION_STOP))
        prefs.edit().clear().apply()
        servers = emptyList()
        showLogin()
    }

    private fun render(running: Boolean, error: String?) {
        statusView?.text = if (running) "Подключено" else "Не подключено"
        statusView?.setTextColor(if (running) accent else Color.WHITE)
        connectBtn?.text = if (running) "Отключить" else "Подключить"
        if (error != null) errorView?.text = "Ошибка подключения: $error"
    }

    private fun deviceHeaders(): Map<String, String> {
        val id = Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) ?: "unknown"
        val hwid = MessageDigest.getInstance("SHA-256").digest("alphavpn:$id".toByteArray())
            .joinToString("") { "%02x".format(it) }.take(32)
        return mapOf(
            "x-hwid" to hwid,
            "x-device-os" to "Android",
            "x-ver-os" to Build.VERSION.RELEASE,
            "x-device-model" to Build.MODEL.filter { it.code in 32..126 }.ifEmpty { "Android" }
        )
    }

    private fun describe(s: SubInfo): String {
        val gb = 1024.0 * 1024 * 1024
        val used = String.format(Locale.US, "%.1f", s.usedBytes / gb)
        val total = if (s.totalBytes > 0) String.format(Locale.US, "%.0f ГБ", s.totalBytes / gb) else "безлимит"
        val until = if (s.expireEpoch > 0)
            SimpleDateFormat("dd.MM.yyyy", Locale.getDefault()).format(Date(s.expireEpoch * 1000)) else "—"
        return "Использовано $used ГБ · $total\nДействует до $until"
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    private fun title(t: String) = TextView(this).apply {
        text = t; textSize = 28f; typeface = Typeface.DEFAULT_BOLD; setTextColor(accent)
        setPadding(0, 0, 0, dp(10))
    }

    private fun label(t: String) = TextView(this).apply {
        text = t; textSize = 14f; setTextColor(dim); setPadding(0, dp(6), 0, dp(6))
    }

    private fun field(hint: String, type: Int) = EditText(this).apply {
        this.hint = hint; inputType = type; setTextColor(Color.WHITE); setHintTextColor(dim)
        layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(52)).apply { topMargin = dp(10) }
    }

    private fun button(t: String, secondary: Boolean = false) = Button(this).apply {
        text = t; isAllCaps = false; gravity = Gravity.CENTER
        setTextColor(if (secondary) Color.WHITE else Color.parseColor("#06120C"))
        setBackgroundColor(if (secondary) Color.parseColor("#1E2A26") else accent)
        layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(52)).apply { topMargin = dp(14) }
    }

    companion object { private const val REQ_VPN = 1 }
}