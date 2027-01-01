package com.kasirjeils.app

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.flutter.plugin.common.EventChannel
import java.util.ArrayDeque

class BcaNotificationListener : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return

        val pkg = sbn.packageName ?: return
        if (pkg == applicationContext.packageName) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val shortText = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim().orEmpty()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim().orEmpty()
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()?.trim().orEmpty()

        val body = when {
            bigText.length >= shortText.length && bigText.isNotEmpty() -> bigText
            shortText.isNotEmpty() -> shortText
            else -> subText
        }

        if (title.isEmpty() && body.isEmpty()) return

        val lowerPkg = pkg.lowercase()
        val lowerCombined = "$title $body".lowercase()
        val isRelevant = lowerPkg.contains("bca") ||
            lowerPkg.contains("merchant") ||
            lowerCombined.contains("bca") ||
            lowerCombined.contains("qris")

        if (!isRelevant) return

        val entry = hashMapOf<String, Any>(
            "id" to "${sbn.key}_${sbn.postTime}",
            "packageName" to pkg,
            "title" to title,
            "text" to body,
            "timestamp" to sbn.postTime
        )
        emit(entry)
    }

    companion object {
        private const val MAX_RECENT = 20
        private val mainHandler = Handler(Looper.getMainLooper())
        private val recent = ArrayDeque<Map<String, Any>>()
        @Volatile
        private var eventSink: EventChannel.EventSink? = null

        fun setEventSink(sink: EventChannel.EventSink?) {
            eventSink = sink
        }

        fun emit(entry: Map<String, Any>) {
            val id = entry["id"] as? String
            synchronized(recent) {
                if (id != null && recent.any { it["id"] == id }) return
                recent.addFirst(entry)
                while (recent.size > MAX_RECENT) {
                    recent.removeLast()
                }
            }
            mainHandler.post {
                eventSink?.success(entry)
            }
        }

        fun getRecent(): List<Map<String, Any>> {
            synchronized(recent) {
                return recent.toList()
            }
        }

        fun clearRecent() {
            synchronized(recent) {
                recent.clear()
            }
        }

        fun isPermissionGranted(context: Context): Boolean {
            val enabledListeners = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners"
            ) ?: return false
            val target = ComponentName(context, BcaNotificationListener::class.java)
            val flat = target.flattenToString()
            return enabledListeners.split(':').any { it.equals(flat, ignoreCase = true) }
        }
    }
}
