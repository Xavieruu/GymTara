package com.gymtara.gymtara

import android.app.*
import android.content.*
import android.os.Build

class ExpiryReceiver : BroadcastReceiver() {
    companion object {
        private const val channel = "membership"
        private const val code = 8241
        private const val advanceDays = 3
        private const val day = 86400000L
        private fun prefs(ctx: Context) = ctx.getSharedPreferences("expiry", Context.MODE_PRIVATE)

        fun allowed(ctx: Context): Boolean {
            val manager = ctx.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(NotificationChannel(
                    channel, "Membership reminders", NotificationManager.IMPORTANCE_DEFAULT
                ))
                if (manager.getNotificationChannel(channel).importance == NotificationManager.IMPORTANCE_NONE) return false
            }
            return manager.areNotificationsEnabled()
        }

        fun clear(ctx: Context) {
            prefs(ctx).edit().clear().apply()
            schedule(ctx)
            ctx.getSystemService(NotificationManager::class.java).cancel(code)
        }

        fun sync(ctx: Context, member: String, expiry: Long, enable: Boolean): Boolean {
            val p = prefs(ctx)
            if (p.contains("member") && p.getString("member", null) != member) clear(ctx)
            if (enable && allowed(ctx)) p.edit().putString("member", member).apply()
            if (!p.contains("member")) return false
            if (expiry != p.getLong("expiry", 0L)) {
                ctx.getSystemService(NotificationManager::class.java).cancel(code)
                p.edit().putLong("expiry", expiry).apply()
                schedule(ctx)
            }
            return allowed(ctx)
        }

        fun restore(ctx: Context) {
            if (prefs(ctx).contains("member")) schedule(ctx)
        }

        private fun schedule(ctx: Context) {
            val alarms = ctx.getSystemService(AlarmManager::class.java)
            val expiry = prefs(ctx).getLong("expiry", 0L)
            for (offset in listOf(advanceDays, 0)) {
                val time = expiry - day * offset
                val intent = Intent(ctx, ExpiryReceiver::class.java).putExtra("due", time)
                val alarm = PendingIntent.getBroadcast(ctx, code + offset, intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                alarms.cancel(alarm)
                if (time > System.currentTimeMillis()) alarms.set(AlarmManager.RTC_WAKEUP, time, alarm)
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            schedule(context)
            return
        }
        val expiry = prefs(context).getLong("expiry", 0L)
        val due = intent.getLongExtra("due", 0L)
        if (expiry == 0L || due !in listOf(expiry, expiry - advanceDays * day) ||
            System.currentTimeMillis() - due !in 0L until 15 * 3600000L || !allowed(context)) return
        val open = PendingIntent.getActivity(context, code,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, channel)
            else @Suppress("DEPRECATION") Notification.Builder(context)
        val notification = builder.setSmallIcon(R.drawable.ic_reminder)
            .setContentTitle("Membership reminder")
            .setContentText(if (expiry == due) "Your last synced plan ends today. Check GymTara for updates."
                else "Your last synced plan ends in $advanceDays days. Check GymTara for updates.")
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setContentIntent(open).setAutoCancel(true).build()
        context.getSystemService(NotificationManager::class.java).notify(code, notification)
    }
}
