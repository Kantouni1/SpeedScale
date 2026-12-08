package com.paodeman.speed

import android.app.AppOpsManager
import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.net.Uri
import android.os.Binder
import android.os.Bundle
import android.util.Log

/** Read-only settings bridge for the LSPosed hook. */
class ConfigProvider : ContentProvider() {
    override fun onCreate(): Boolean = true

    override fun call(method: String, arg: String?, extras: Bundle?): Bundle {
        if (method != "getConfig") return Bundle()
        val ctx = context ?: return Bundle()
        val prefs = ctx.getSharedPreferences(MainActivity.PREFS, 0)
        val allowedPackages = prefs.getString("packages", "")
            .orEmpty()
            .lineSequence()
            .map { it.trim() }
            .filter { it.isNotEmpty() }
            .toSet()

        val callingUid = Binder.getCallingUid()
        if (callingUid != android.os.Process.myUid()) {
            val requestedPackage = extras?.getString("callerPackage").orEmpty()
            val appOps = ctx.getSystemService(AppOpsManager::class.java)
            val packageMatchesUid = try {
                if (requestedPackage.isBlank()) {
                    false
                } else {
                    appOps.checkPackage(callingUid, requestedPackage)
                    true
                }
            } catch (_: SecurityException) {
                false
            } catch (_: IllegalArgumentException) {
                false
            }
            if (!packageMatchesUid || requestedPackage !in allowedPackages) {
                DiagnosticLog.event(ctx, "rejected", "外部配置请求被拒绝（调用身份或目标名单不匹配）")
                Log.w("Paodeman", "Rejected config request from uid=$callingUid")
                return Bundle()
            }
            DiagnosticLog.event(ctx, requestedPackage, "已接收目标应用配置请求：$requestedPackage；enabled=${prefs.getBoolean("enabled", false)}")
        }

        return Bundle().apply {
            putBoolean("enabled", prefs.getBoolean("enabled", false))
            putFloat("ratio", prefs.getFloat("ratio", 0.25f).coerceIn(0.01f, 1f))
            putString("packages", allowedPackages.joinToString("\n"))
        }
    }

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?
    ): Cursor? = null

    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0
    override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<out String>?): Int = 0
}
