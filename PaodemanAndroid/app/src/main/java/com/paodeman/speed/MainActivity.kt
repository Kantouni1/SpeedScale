package com.paodeman.speed

import android.app.Activity
import android.app.AlertDialog
import android.content.Intent
import android.content.ClipData
import android.content.ClipboardManager
import android.location.Location
import android.net.Uri
import android.os.Build
import android.widget.ScrollView
import android.graphics.Typeface
import android.os.Bundle
import android.widget.Button
import android.widget.CheckBox
import android.widget.LinearLayout
import android.widget.SeekBar
import android.widget.TextView
import android.widget.Toast
import java.util.Locale

class MainActivity : Activity() {
    companion object {
        const val PREFS = "paodeman_settings"
    }

    private val prefs by lazy { getSharedPreferences(PREFS, MODE_PRIVATE) }
    private lateinit var ratioText: TextView
    private lateinit var ratioBar: SeekBar
    private val selectedPackages = linkedSetOf<String>()
    private lateinit var packageSummary: TextView
    private lateinit var savedStatus: TextView
    private lateinit var enabled: CheckBox
    private lateinit var logView: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(28, 36, 28, 24)
        }

        root.addView(TextView(this).apply {
            text = "跑得慢 · Android 0.2.1-diag"
            textSize = 23f
        })
        root.addView(TextView(this).apply {
            text = "对指定应用读取到的 Android Location.getSpeed() 数值按比例处理。不会更改真实 GNSS 原始定位数据。"
            textSize = 14f
            setPadding(0, 18, 0, 18)
        })

        enabled = CheckBox(this).apply {
            text = "启用速度比例处理"
            isChecked = prefs.getBoolean("enabled", false)
        }
        root.addView(enabled)

        ratioText = TextView(this).apply {
            textSize = 18f
            setPadding(0, 18, 0, 6)
        }
        root.addView(ratioText)

        ratioBar = SeekBar(this).apply {
            max = 100
            progress = (prefs.getFloat("ratio", 0.25f) * 100).toInt().coerceIn(1, 100)
            setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                override fun onProgressChanged(seekBar: SeekBar?, progress: Int, fromUser: Boolean) {
                    updateRatioLabel(progress.coerceAtLeast(1))
                }
                override fun onStartTrackingTouch(seekBar: SeekBar?) {}
                override fun onStopTrackingTouch(seekBar: SeekBar?) {}
            })
        }
        root.addView(ratioBar)
        updateRatioLabel(ratioBar.progress.coerceAtLeast(1))

        selectedPackages.addAll(savedPackages())
        root.addView(TextView(this).apply {
            text = "测试应用"
            textSize = 20f
            setPadding(0, 20, 0, 6)
        })
        packageSummary = TextView(this).apply {
            textSize = 15f
            setTextIsSelectable(true)
            setPadding(0, 6, 0, 8)
        }
        root.addView(packageSummary)
        root.addView(Button(this).apply {
            text = "选择已安装的应用"
            setOnClickListener { chooseApplications() }
        })
        root.addView(Button(this).apply {
            text = "清除选择"
            setOnClickListener { selectedPackages.clear(); updateSelection() }
        })
        savedStatus = TextView(this).apply {
            textSize = 14f
            setPadding(0, 8, 0, 8)
        }
        root.addView(savedStatus)
        updateSelection()

        root.addView(Button(this).apply {
            text = "保存设置"
            setOnClickListener {
                if (enabled.isChecked && selectedPackages.isEmpty()) {
                    DiagnosticLog.add(this@MainActivity, "未保存：已启用但没有选择测试应用")
                    refreshLog()
                    Toast.makeText(this@MainActivity, "请先选择测试应用", Toast.LENGTH_LONG).show()
                    return@setOnClickListener
                }
                val saved = prefs.edit()
                    .putBoolean("enabled", enabled.isChecked)
                    .putFloat("ratio", ratioBar.progress.coerceAtLeast(1) / 100f)
                    .putString("packages", selectedPackages.joinToString("\n"))
                    .commit()
                DiagnosticLog.add(this@MainActivity, "设置保存" + if (saved) "成功" else "失败")
                DiagnosticLog.add(this@MainActivity, "启用=" + enabled.isChecked + "；比例=" + ratioBar.progress.coerceAtLeast(1) + "%；已选数量=" + selectedPackages.size)
                if (saved) {
                    for (pkg in selectedPackages) DiagnosticLog.add(this@MainActivity, "已保存目标：" + pkg)
                }
                updateSelection()
                refreshLog()
                Toast.makeText(this@MainActivity, if (saved) "设置已保存" else "保存失败", Toast.LENGTH_SHORT).show()
            }
        })

        root.addView(TextView(this).apply {
            text = "使用前请在 LSPosed 中启用本模块并勾选目标应用。修改设置后，强制停止并重新启动目标应用。"
            textSize = 12f
            setPadding(0, 18, 0, 0)
        })
        root.addView(TextView(this).apply {
            text = "故障诊断"
            textSize = 21f
            setPadding(0, 24, 0, 8)
        })
        root.addView(TextView(this).apply {
            text = "本地自检只验证数学计算、Android Location 测试对象和本应用配置接口，不代表第三方应用已经加载模块。配置日志只记录已到达本应用的请求。"
            textSize = 14f
        })
        root.addView(Button(this).apply {
            text = "运行本地自检"
            setOnClickListener { runDiagnostics() }
        })
        root.addView(Button(this).apply {
            text = "刷新日志"
            setOnClickListener { refreshLog() }
        })
        root.addView(Button(this).apply {
            text = "复制日志"
            setOnClickListener {
                refreshLog()
                getSystemService(ClipboardManager::class.java).setPrimaryClip(
                    ClipData.newPlainText("跑得慢诊断", logView.text)
                )
                Toast.makeText(this@MainActivity, "已复制", Toast.LENGTH_SHORT).show()
            }
        })
        root.addView(Button(this).apply {
            text = "清空日志"
            setOnClickListener { DiagnosticLog.clear(this@MainActivity); refreshLog() }
        })
        logView = TextView(this).apply {
            textSize = 15f
            typeface = Typeface.MONOSPACE
            setTextIsSelectable(true)
            setPadding(0, 12, 0, 12)
        }
        root.addView(logView)
        root.addView(TextView(this).apply {
            text = "如果目标应用启动后日志没有新请求，请截图本页，并查看 LSPosed 管理器中的模块日志（搜索 Paodeman）。没有请求不能证明模块加载成功或失败。"
            textSize = 13f
        })
        DiagnosticLog.add(this, "控制界面打开：Android ${Build.VERSION.RELEASE} / SDK ${Build.VERSION.SDK_INT}")
        refreshLog()
        setContentView(ScrollView(this).apply { addView(root) })
    }

    override fun onResume() {
        super.onResume()
        if (::logView.isInitialized) refreshLog()
    }

    private fun refreshLog() {
        logView.text = DiagnosticLog.read(this).ifBlank { "暂无日志" }
    }

    private fun runDiagnostics() {
        val savedRatio = prefs.getFloat("ratio", 0.25f).coerceIn(0.01f, 1f)
        DiagnosticLog.add(this, "=== 本地自检开始 ===")
        try {
            val sample = Location("local-test").apply { speed = 80f / 3.6f }
            val raw = sample.speed * 3.6f
            val result = SpeedScale.apply(sample.speed, savedRatio) * 3.6f
            val pass = kotlin.math.abs(result - raw * savedRatio) < 0.01f
            DiagnosticLog.add(this, String.format(Locale.US,
                "合成速度 %.1f km/h → %.1f km/h；比例 %.0f%%；计算%s",
                raw, result, savedRatio * 100f, if (pass) "通过" else "失败"))
            DiagnosticLog.add(this, "测试对象 hasSpeed=${sample.hasSpeed()}；非真实定位")
        } catch (t: Throwable) {
            DiagnosticLog.add(this, "本地计算失败：${t.javaClass.simpleName}")
        }
        try {
            val b = contentResolver.call(Uri.parse("content://com.paodeman.speed.config"), "getConfig", null, null)
            DiagnosticLog.add(this, "本应用配置读取：" + if (b?.containsKey("ratio") == true)
                "成功；enabled=${b.getBoolean("enabled")}；ratio=${b.getFloat("ratio")}" else "失败或无数据")
        } catch (t: Throwable) {
            DiagnosticLog.add(this, "本应用配置读取异常：${t.javaClass.simpleName}")
        }
        DiagnosticLog.add(this, "已保存目标数量：" + savedPackages().size)
        DiagnosticLog.add(this, "外部模块加载：未由本地自检验证")
        refreshLog()
    }

    private fun savedPackages(): Set<String> =
        prefs.getString("packages", "").orEmpty().lineSequence()
            .map { it.trim() }.filter { it.isNotEmpty() && it != "com.example.app" }.toSet()

    private fun updateSelection() {
        packageSummary.text = if (selectedPackages.isEmpty()) "尚未选择测试应用" else
            selectedPackages.joinToString("\n") { pkg ->
                val label = try {
                    packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
                } catch (_: Exception) { pkg }
                label + "\n" + pkg
            }
        val persisted = savedPackages()
        savedStatus.text = "已保存目标：" + persisted.size + " 个；" +
            (if (prefs.getBoolean("enabled", false)) "开关已开启" else "开关已关闭") +
            if (persisted != selectedPackages) "\n选择尚未保存" else if (persisted.isEmpty()) "\n未配置目标应用" else "\n名单已保存（不代表 LSPosed 已加载）"
    }

    @Suppress("DEPRECATION")
    private fun chooseApplications() {
        try {
            val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
            val choices = packageManager.queryIntentActivities(launcher, 0)
                .filter { it.activityInfo.packageName != packageName }
                .distinctBy { it.activityInfo.packageName }
                .map { Pair(it.loadLabel(packageManager).toString(), it.activityInfo.packageName) }
                .sortedBy { it.first.lowercase(Locale.getDefault()) }
            if (choices.isEmpty()) {
                DiagnosticLog.add(this, "应用列表为空：未查询到可启动应用")
                refreshLog()
                Toast.makeText(this, "未发现可选应用", Toast.LENGTH_LONG).show()
                return
            }
            val labels = choices.map { it.first + "\n" + it.second }.toTypedArray()
            val draft = selectedPackages.toMutableSet()
            val checked = BooleanArray(choices.size) { choices[it].second in draft }
            AlertDialog.Builder(this)
                .setTitle("选择自己的测试应用")
                .setMultiChoiceItems(labels, checked) { _, i, isChecked ->
                    if (isChecked) draft.add(choices[i].second) else draft.remove(choices[i].second)
                }
                .setNegativeButton("取消", null)
                .setPositiveButton("确定") { _, _ ->
                    selectedPackages.clear()
                    selectedPackages.addAll(draft)
                    updateSelection()
                }.show()
        } catch (e: Exception) {
            DiagnosticLog.add(this, "应用列表读取失败：" + e.javaClass.simpleName)
            refreshLog()
        }
    }

    private fun updateRatioLabel(value: Int) {
        ratioText.text = String.format(Locale.getDefault(), "速度比例：%d%%", value)
    }
}
