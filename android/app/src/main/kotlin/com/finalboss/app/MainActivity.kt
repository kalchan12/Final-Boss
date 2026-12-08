package com.finalboss.app

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var gameLockChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        handleLockExtras(intent)

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        )
        gameLockChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> {
                    result.success(buildStatusMap())
                }
                "updateConfig" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val blockedList = call.argument<List<String>>("blockedPackages") ?: emptyList()
                    val unlockedUntilMs = (call.argument<Number>("unlockedUntilMs") ?: 0L).toLong()

                    GameLockStore.updateConfig(
                        context = this,
                        enabled = enabled,
                        blockedPackages = blockedList.toSet(),
                        unlockedUntilMs = unlockedUntilMs,
                    )
                    AppBlockerAccessibilityService.syncNotification(this)
                    result.success(buildStatusMap())
                }
                "clearLaunchRequest" -> {
                    GameLockStore.clearLaunchRequest(this)
                    result.success(null)
                }
                "openAccessibilitySettings" -> {
                    val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(null)
                }
                "listInstalledApps" -> {
                    result.success(queryLaunchableApps())
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleLockExtras(intent)
        if (intent.getBooleanExtra(EXTRA_OPEN_GAME_LOCK, false)) {
            gameLockChannel?.invokeMethod("onGameLockTriggered", buildStatusMap())
        }
    }

    private fun handleLockExtras(intent: Intent?) {
        if (intent?.getBooleanExtra(EXTRA_OPEN_GAME_LOCK, false) == true) {
            val pkg = intent.getStringExtra(EXTRA_BLOCKED_PACKAGE)
            if (!pkg.isNullOrBlank()) {
                // Ensure launch flag persists until Flutter reads and clears it.
                GameLockStore.updateConfig(
                    context = this,
                    enabled = GameLockStore.isEnabled(this),
                    blockedPackages = GameLockStore.getBlockedPackages(this),
                    unlockedUntilMs = GameLockStore.getUnlockedUntilMs(this),
                )
            }
        }
    }

    private fun buildStatusMap(): Map<String, Any?> {
        return mapOf(
            "enabled" to GameLockStore.isEnabled(this),
            "accessibilityEnabled" to isAccessibilityServiceEnabled(),
            "blockedPackages" to GameLockStore.getBlockedPackages(this).sorted(),
            "unlockedUntilMs" to GameLockStore.getUnlockedUntilMs(this),
            "blockedCount" to GameLockStore.getBlockedCount(this),
            "launchRequested" to GameLockStore.isLaunchRequested(this),
            "lastBlockedPackage" to GameLockStore.getLastBlockedPackage(this),
        )
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expectedComponent = ComponentName(this, AppBlockerAccessibilityService::class.java)
            .flattenToString()
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false

        return enabledServices.split(':')
            .any { it.equals(expectedComponent, ignoreCase = true) }
    }

    private fun queryLaunchableApps(): List<Map<String, String>> {
        val pm = packageManager
        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveInfos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(mainIntent, PackageManager.ResolveInfoFlags.of(0L))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(mainIntent, 0)
        }

        val apps = resolveInfos
            .mapNotNull { info ->
                val pkg = info.activityInfo?.packageName ?: return@mapNotNull null
                if (pkg == packageName) return@mapNotNull null
                val label = info.loadLabel(pm)?.toString()?.trim().orEmpty()
                if (label.isEmpty()) return@mapNotNull null
                pkg to label
            }
            .distinctBy { it.first }
            .sortedBy { it.second.lowercase() }
            .map { (pkg, label) ->
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                )
            }

        return apps
    }

    companion object {
        const val CHANNEL_NAME = "com.finalboss.app/game_lock"
        const val EXTRA_OPEN_GAME_LOCK = "open_game_lock"
        const val EXTRA_BLOCKED_PACKAGE = "blocked_package"
    }
}
