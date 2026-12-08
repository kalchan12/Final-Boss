package com.finalboss.app

import android.accessibilityservice.AccessibilityService
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.view.accessibility.AccessibilityEvent

/**
 * Watches only TYPE_WINDOW_STATE_CHANGED package names per SECURITY.md section 9.
 * Never reads screen text, notifications, or keystrokes.
 */
class AppBlockerAccessibilityService : AccessibilityService() {

    private var lastTriggerAtMs: Long = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        syncNotification(this)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return
        }

        val foregroundPkg = event.packageName?.toString()
        val nowMs = System.currentTimeMillis()
        if (!GameLockStore.shouldBlockPackage(this, foregroundPkg, nowMs)) {
            return
        }

        // Prevent rapid relaunch loops if Android emits back-to-back window events.
        if (nowMs - lastTriggerAtMs < 800L) {
            return
        }
        lastTriggerAtMs = nowMs

        if (foregroundPkg != null) {
            GameLockStore.recordBlockedEvent(this, foregroundPkg)
        }

        val lockIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra(MainActivity.EXTRA_OPEN_GAME_LOCK, true)
            putExtra(MainActivity.EXTRA_BLOCKED_PACKAGE, foregroundPkg)
        }
        startActivity(lockIntent)
    }

    override fun onInterrupt() {
        // Required override; no-op.
    }

    override fun onUnbind(intent: Intent?): Boolean {
        cancelNotification(this)
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        cancelNotification(this)
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL_ID = "final_boss_game_lock"
        private const val NOTIFICATION_ID = 4041

        fun syncNotification(context: Context) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (!GameLockStore.isEnabled(context)) {
                nm.cancel(NOTIFICATION_ID)
                return
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Study Lock Active",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Visible reminder while parent game lock is active"
                    setShowBadge(false)
                }
                nm.createNotificationChannel(channel)
            }

            val openIntent = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pendingIntent = PendingIntent.getActivity(context, 0, openIntent, pendingFlags)

            val unlocked = System.currentTimeMillis() < GameLockStore.getUnlockedUntilMs(context)
            val contentText = if (unlocked) {
                "Apps unlocked for today after study check"
            } else {
                "Selected apps lock until today's study question is answered"
            }

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            val notification = builder
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("Final Boss Study Lock")
                .setContentText(contentText)
                .setOngoing(true)
                .setContentIntent(pendingIntent)
                .build()

            nm.notify(NOTIFICATION_ID, notification)
        }

        fun cancelNotification(context: Context) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(NOTIFICATION_ID)
        }
    }
}
