package com.finalboss.app

import android.content.Context
import android.content.SharedPreferences

/**
 * Stores only minimal game-lock state on device per SECURITY.md section 9:
 * enabled flag, blocked package names, unlocked-until timestamp, and block count.
 */
object GameLockStore {
    private const val PREFS_NAME = "final_boss_game_lock"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_BLOCKED_PACKAGES = "blocked_packages"
    private const val KEY_UNLOCKED_UNTIL_MS = "unlocked_until_ms"
    private const val KEY_BLOCKED_COUNT = "blocked_count"
    private const val KEY_LAUNCH_REQUESTED = "launch_requested"
    private const val KEY_LAST_BLOCKED_PKG = "last_blocked_pkg"
    private const val KEY_PARENT_PIN_HASH = "parent_pin_hash"
    private const val KEY_PARENT_PIN_SALT = "parent_pin_salt"

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_ENABLED, false)

    fun getBlockedPackages(context: Context): Set<String> =
        prefs(context).getStringSet(KEY_BLOCKED_PACKAGES, emptySet())?.toSet() ?: emptySet()

    fun getUnlockedUntilMs(context: Context): Long =
        prefs(context).getLong(KEY_UNLOCKED_UNTIL_MS, 0L)

    fun getBlockedCount(context: Context): Int =
        prefs(context).getInt(KEY_BLOCKED_COUNT, 0)

    fun isLaunchRequested(context: Context): Boolean =
        prefs(context).getBoolean(KEY_LAUNCH_REQUESTED, false)

    fun getLastBlockedPackage(context: Context): String? =
        prefs(context).getString(KEY_LAST_BLOCKED_PKG, null)

    fun updateConfig(
        context: Context,
        enabled: Boolean,
        blockedPackages: Set<String>,
        unlockedUntilMs: Long,
    ) {
        prefs(context).edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putStringSet(KEY_BLOCKED_PACKAGES, blockedPackages)
            .putLong(KEY_UNLOCKED_UNTIL_MS, unlockedUntilMs)
            .apply()
    }

    fun shouldBlockPackage(context: Context, packageName: String?, nowMs: Long): Boolean {
        if (packageName.isNullOrBlank()) return false
        if (packageName == context.packageName) return false
        if (!isEnabled(context)) return false
        if (nowMs < getUnlockedUntilMs(context)) return false
        return getBlockedPackages(context).contains(packageName)
    }

    fun recordBlockedEvent(context: Context, packageName: String) {
        val nextCount = getBlockedCount(context) + 1
        prefs(context).edit()
            .putInt(KEY_BLOCKED_COUNT, nextCount)
            .putBoolean(KEY_LAUNCH_REQUESTED, true)
            .putString(KEY_LAST_BLOCKED_PKG, packageName)
            .apply()
    }

    fun clearLaunchRequest(context: Context) {
        prefs(context).edit()
            .putBoolean(KEY_LAUNCH_REQUESTED, false)
            .apply()
    }

    fun getParentPinHash(context: Context): String? =
        prefs(context).getString(KEY_PARENT_PIN_HASH, null)

    fun getParentPinSalt(context: Context): String? =
        prefs(context).getString(KEY_PARENT_PIN_SALT, null)

    fun setParentPin(context: Context, hashHex: String?, saltHex: String?) {
        prefs(context).edit()
            .putString(KEY_PARENT_PIN_HASH, hashHex)
            .putString(KEY_PARENT_PIN_SALT, saltHex)
            .apply()
    }
}
