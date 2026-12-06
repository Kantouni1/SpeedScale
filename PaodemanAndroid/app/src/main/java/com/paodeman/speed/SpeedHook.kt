package com.paodeman.speed

import android.location.Location
import android.net.Uri
import android.os.Bundle
import de.robv.android.xposed.AndroidAppHelper
import de.robv.android.xposed.IXposedHookLoadPackage
import de.robv.android.xposed.XC_MethodHook
import de.robv.android.xposed.XposedBridge
import de.robv.android.xposed.XposedHelpers
import de.robv.android.xposed.callbacks.XC_LoadPackage

class SpeedHook : IXposedHookLoadPackage {
    @Volatile private var cachedAt = 0L
    @Volatile private var cachedEnabled = false
    @Volatile private var cachedRatio = 1f
    @Volatile private var cachedPackages = emptySet<String>()

    override fun handleLoadPackage(lpparam: XC_LoadPackage.LoadPackageParam) {
        if (lpparam.packageName == "com.paodeman.speed") return

        try {
            XposedHelpers.findAndHookMethod(
                Location::class.java,
                "getSpeed",
                object : XC_MethodHook() {
                    override fun afterHookedMethod(param: MethodHookParam) {
                        val config = readConfig(lpparam.packageName) ?: return
                        if (!config.first || lpparam.packageName !in config.third) return
                        val original = param.result as? Float ?: return
                        param.result = SpeedScale.apply(original, config.second)
                    }
                }
            )
            XposedBridge.log("Paodeman: hooked Location.getSpeed in ${lpparam.packageName}")
        } catch (t: Throwable) {
            XposedBridge.log("Paodeman: hook failed in ${lpparam.packageName}: $t")
        }
    }

    private fun readConfig(callerPackage: String): Triple<Boolean, Float, Set<String>>? {
        val now = System.currentTimeMillis()
        if (now - cachedAt < 1000L) {
            return Triple(cachedEnabled, cachedRatio, cachedPackages)
        }

        return try {
            val app = AndroidAppHelper.currentApplication() ?: return null
            val request = Bundle().apply { putString("callerPackage", callerPackage) }
            val config = app.contentResolver.call(
                Uri.parse("content://com.paodeman.speed.config"),
                "getConfig",
                null,
                request
            ) ?: return null

            cachedEnabled = config.getBoolean("enabled", false)
            cachedRatio = config.getFloat("ratio", 1f).coerceIn(0.01f, 1f)
            cachedPackages = config.getString("packages", "")
                .lineSequence()
                .map { it.trim() }
                .filter { it.isNotEmpty() }
                .toSet()
            cachedAt = now
            Triple(cachedEnabled, cachedRatio, cachedPackages)
        } catch (t: Throwable) {
            XposedBridge.log("Paodeman: config read failed: $t")
            null
        }
    }
}
