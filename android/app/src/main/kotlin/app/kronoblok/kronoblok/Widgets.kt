package app.kronoblok.kronoblok

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import java.util.Calendar
import java.util.GregorianCalendar
import java.util.TimeZone
import java.util.concurrent.Executors

/** What the home-screen widgets have in common: when they are redrawn, and how they open the app. */
object Widgets {
    const val ACTION_MIDNIGHT = "app.kronoblok.widget.MIDNIGHT"
    const val INK = 0xFF2A2140.toInt()
    const val PRIMARY = 0xFF3B2F5C.toInt()
    const val MUTED = 0xFF7D7491.toInt()
    const val SURFACE = 0xFFF8F6FC.toInt()

    private val io = Executors.newSingleThreadExecutor()

    /** Replaced in tests. */
    var now: () -> Long = System::currentTimeMillis

    fun today(): Int = Civil.local(now(), TimeZone.getDefault())

    /** Does [work] away from the main thread, because the files may be slow to answer. */
    fun later(pending: BroadcastReceiver.PendingResult?, work: () -> Unit) = io.execute {
        try { work() } catch (_: Exception) {
            // The next update tries again.
        } finally { pending?.finish() }
    }

    fun ids(context: Context, provider: Class<*>): IntArray =
        AppWidgetManager.getInstance(context).getAppWidgetIds(ComponentName(context, provider))

    /** Redraws every widget from the files. */
    fun refresh(context: Context, pending: BroadcastReceiver.PendingResult? = null) {
        val app = context.applicationContext
        ToolboxWidget.refresh(app)
        later(pending) {
            schedule(app)
            for (id in ids(app, DaymarkWidget::class.java)) DaymarkWidget.draw(app, id)
            for (id in ids(app, DaymarkListWidget::class.java)) DaymarkListWidget.draw(app, id)
            for (id in ids(app, MeigenWidget::class.java)) MeigenWidget.draw(app, id, next = false)
        }
    }

    /** The first moment of the next local day. */
    fun nextMidnight(now: Long, zone: TimeZone): Long = GregorianCalendar(zone).apply {
        timeInMillis = now
        add(Calendar.DAY_OF_MONTH, 1)
        set(Calendar.HOUR_OF_DAY, 0)
        set(Calendar.MINUTE, 0)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)
    }.timeInMillis

    /**
     * Asks to be called when the day changes, for as long as a Daymark widget is on the home screen. The alarm does not
     * wake the phone: nobody is looking then, and Android delivers it as soon as somebody is.
     */
    fun schedule(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val intent = PendingIntent.getBroadcast(context, 0,
            Intent(context, WidgetClockReceiver::class.java).setAction(ACTION_MIDNIGHT),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        if (ids(context, DaymarkWidget::class.java).isEmpty() && ids(context, DaymarkListWidget::class.java).isEmpty()) {
            alarms.cancel(intent)
        } else {
            alarms.setAndAllowWhileIdle(AlarmManager.RTC, nextMidnight(now(), TimeZone.getDefault()), intent)
        }
    }

    /** Opens the app at [target], such as `daymark/<ID>`. The action keeps each widget's intent apart from the others. */
    fun open(context: Context, id: Int, target: String): PendingIntent = PendingIntent.getActivity(context, id,
        openIntent(context, "$id/$target").putExtra(ChronoReminder.EXTRA_OPEN, target),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    fun openIntent(context: Context, name: String): Intent = Intent(context, MainActivity::class.java)
        .setAction("app.kronoblok.widget.OPEN/$name")
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
}

/** Redraws the widgets when the day, the clock or the time zone changes, and after a restart or an update. */
class WidgetClockReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Widgets.ACTION_MIDNIGHT, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> Widgets.refresh(context, goAsync())
        }
    }
}
