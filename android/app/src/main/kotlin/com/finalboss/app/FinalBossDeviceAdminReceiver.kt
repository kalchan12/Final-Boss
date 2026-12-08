package com.finalboss.app

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent

/**
 * Used exclusively to prevent accidental uninstallation while Study Lock is active
 * (SECURITY.md section 9). No device wipe or remote lock policies are declared.
 */
class FinalBossDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence {
        return context.getString(R.string.device_admin_disable_warning)
    }
}
