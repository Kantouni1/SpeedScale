package com.paodeman.speed

import android.app.Activity
import android.os.Bundle
import android.view.Gravity
import android.widget.Button
import android.widget.CheckBox
import android.widget.EditText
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
    private lateinit var packages: EditText
    private lateinit var enabled: CheckBox

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(28, 36, 28, 24)
        }

        root.addView(TextView(this).apply {
            text = "跑得慢 · Android 0.1.2-alpha"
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

        root.addView(TextView(this).apply {
            text = "目标应用包名（每行一个）"
            setPadding(0, 20, 0, 6)
        })
        packages = EditText(this).apply {
            minLines = 4
            gravity = Gravity.TOP
            hint = "com.example.app"
            setText(prefs.getString("packages", "") ?: "")
        }
        root.addView(packages, LinearLayout.LayoutParams(-1, 0, 1f))

        root.addView(Button(this).apply {
            text = "保存设置"
            setOnClickListener {
                val packageLines = packages.text.toString()
                    .lineSequence()
                    .map { it.trim() }
                    .filter { it.isNotEmpty() }
                    .distinct()
                    .joinToString("\n")
                prefs.edit()
                    .putBoolean("enabled", enabled.isChecked)
                    .putFloat("ratio", ratioBar.progress.coerceAtLeast(1) / 100f)
                    .putString("packages", packageLines)
                    .apply()
                Toast.makeText(
                    this@MainActivity,
                    "设置已保存。请在 LSPosed 中启用模块并勾选目标应用，再重启目标应用。",
                    Toast.LENGTH_LONG
                ).show()
            }
        })

        root.addView(TextView(this).apply {
            text = "使用前请在 LSPosed 中启用本模块并勾选目标应用。修改设置后，强制停止并重新启动目标应用。"
            textSize = 12f
            setPadding(0, 18, 0, 0)
        })
        setContentView(root)
    }

    private fun updateRatioLabel(value: Int) {
        ratioText.text = String.format(Locale.getDefault(), "速度比例：%d%%", value)
    }
}
