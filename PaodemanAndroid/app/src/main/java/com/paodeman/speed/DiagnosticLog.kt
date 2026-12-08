package com.paodeman.speed

import android.content.Context
import android.os.SystemClock
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Bounded local log; no coordinates or live speed values are stored. */
object DiagnosticLog {
    private const val PREF = "paodeman_diagnostics"
    private val recent = LinkedHashMap<String, Long>()

    @Synchronized fun add(ctx: Context, message: String) {
        val p = ctx.getSharedPreferences(PREF, Context.MODE_PRIVATE)
        val stamp = SimpleDateFormat("MM-dd HH:mm:ss", Locale.US).format(Date())
        val old = p.getString("lines", "").orEmpty()
        val line = "$stamp  " + message.replace('\n', ' ').take(300)
        val next = (old.lineSequence().filter { it.isNotBlank() }.toList() + line)
            .takeLast(80).joinToString("\n")
        p.edit().putString("lines", next).apply()
    }

    @Synchronized fun event(ctx: Context, key: String, message: String) {
        val now = SystemClock.elapsedRealtime()
        val last = recent[key]
        if (last != null && now - last < 15000L) return
        if (recent.size >= 100) recent.clear()
        recent[key] = now
        add(ctx, message)
    }

    @Synchronized fun read(ctx: Context): String =
        ctx.getSharedPreferences(PREF, Context.MODE_PRIVATE).getString("lines", "").orEmpty()

    @Synchronized fun clear(ctx: Context) {
        recent.clear()
        ctx.getSharedPreferences(PREF, Context.MODE_PRIVATE).edit().clear().apply()
    }
}
