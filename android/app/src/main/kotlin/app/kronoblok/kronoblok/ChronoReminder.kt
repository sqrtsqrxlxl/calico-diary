package app.kronoblok.kronoblok

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.text.format.DateFormat
import java.util.Date

/**
 * The repeating "fill in Kronoblok" notification. The interval and the next due time are kept in private preferences,
 * and one alarm is set at a time, so it goes on working while the app is closed.
 *
 * The alarm is inexact on purpose: Android may deliver it some minutes late to save battery, and in return no
 * exact-alarm permission is needed. Due times are counted from the previous due time, so lateness never adds up.
 */
object ChronoReminder {
    private const val PREFS = "chrono_reminder"
    private const val CHANNEL = "kronoblok_reminders"
    private const val NOTIFICATION = 1
    const val ACTION_FIRE = "app.kronoblok.reminder.FIRE"
    const val EXTRA_OPEN = "open"
    private const val MINUTE = 60_000L

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

    /**
     * The first due time after [now] on the same rhythm as [due], and never more than one interval away, even when the
     * clock was set back.
     */
    fun nextAfter(due: Long, interval: Long, now: Long): Long =
        if (due > now) minOf(due, now + interval) else due + ((now - due) / interval + 1) * interval

    /** What the settings panel shows: the interval (0 is off), the next due time, and whether Android lets it show. */
    fun status(context: Context): Map<String, Any> = mapOf(
        "minutes" to prefs(context).getInt("minutes", 0),
        "next" to prefs(context).getLong("next", 0L),
        "allowed" to allowed(context),
    )

    private fun allowed(context: Context): Boolean {
        createChannel(context)
        val manager = manager(context)
        return manager.areNotificationsEnabled() && (Build.VERSION.SDK_INT < 26 ||
            manager.getNotificationChannel(CHANNEL).importance != NotificationManager.IMPORTANCE_NONE)
    }

    /** Starts reminding every [minutes] from now, or stops when it is 0. */
    fun set(context: Context, minutes: Int) {
        require(minutes in 0..24 * 60)
        val next = if (minutes == 0) 0L else System.currentTimeMillis() + minutes * MINUTE
        prefs(context).edit().putInt("minutes", minutes).putLong("next", next).apply()
        if (minutes == 0) {
            context.getSystemService(AlarmManager::class.java).cancel(alarm(context))
            manager(context).cancel(NOTIFICATION)
        } else schedule(context, next)
    }

    /**
     * Puts the alarm back after a restart or an update, which clear it, or after the clock was changed. One missed
     * meanwhile is shown now.
     */
    fun restore(context: Context) {
        if (prefs(context).getInt("minutes", 0) == 0) return
        if (prefs(context).getLong("next", 0L) <= System.currentTimeMillis()) fire(context) else keep(context)
    }

    /** Sets the alarm for the one still to come. */
    private fun keep(context: Context) {
        val next = nextAfter(prefs(context).getLong("next", 0L), prefs(context).getInt("minutes", 0) * MINUTE,
            System.currentTimeMillis())
        prefs(context).edit().putLong("next", next).apply()
        schedule(context, next)
    }

    fun fire(context: Context) {
        val interval = prefs(context).getInt("minutes", 0) * MINUTE
        if (interval == 0L) return
        val due = prefs(context).getLong("next", 0L)
        val now = System.currentTimeMillis()
        // An alarm that was already on its way when the interval changed.
        if (due > now) { keep(context); return }
        val next = nextAfter(due, interval, now)
        prefs(context).edit().putLong("next", next).apply()
        schedule(context, next)
        if (allowed(context)) show(context, due - interval)
    }

    private fun alarm(context: Context) = PendingIntent.getBroadcast(context, 0,
        Intent(context, ChronoReminderReceiver::class.java).setAction(ACTION_FIRE),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    private fun schedule(context: Context, at: Long) {
        context.getSystemService(AlarmManager::class.java)
            .setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm(context))
    }

    /** Also renames it, when the language has changed. */
    fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        manager(context).createNotificationChannel(
            NotificationChannel(CHANNEL, Words.text(context, R.string.reminderChannel), NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = Words.text(context, R.string.reminderChannelBody)
            })
    }

    private fun show(context: Context, since: Long) {
        val open = PendingIntent.getActivity(context, 1,
            Intent(context, MainActivity::class.java).putExtra(EXTRA_OPEN, "kronoblok")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
            else Notification.Builder(context).setDefaults(Notification.DEFAULT_ALL)
        manager(context).notify(NOTIFICATION, builder
            .setSmallIcon(R.drawable.ic_reminder)
            .setColor(context.getColor(R.color.launcher_background))
            .setContentTitle(Words.text(context, R.string.reminderTitle))
            .setContentText(Words.text(context, R.string.reminderBody,
                "time" to DateFormat.getTimeFormat(Words.context(context)).format(Date(since))))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setContentIntent(open)
            .setAutoCancel(true)
            .build())
    }

}

class ChronoReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ChronoReminder.ACTION_FIRE -> ChronoReminder.fire(context)
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED -> ChronoReminder.restore(context)
        }
    }
}
