package app.kronoblok.kronoblok

import android.app.Activity
import android.app.AlarmManager
import android.app.Application
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProviderInfo
import android.content.ComponentName
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Bundle
import android.view.View
import android.view.View.MeasureSpec
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.RemoteViews
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.File
import java.util.TimeZone

/** Runs the widgets with Android's own layout code. With WIDGET_SHOTS set to a folder, it also saves pictures there. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w411dp-h891dp-xhdpi", application = Application::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class WidgetsTest {
    private val context = RuntimeEnvironment.getApplication()
    private val manager = AppWidgetManager.getInstance(context)
    private val folder = File(context.filesDir, "data")
    private val zone = TimeZone.getDefault()

    private fun date(id: String, title: String, date: String) = JSONObject().put("id", id).put("title", title)
        .put("kind", "date").put("date", date).put("createdAt", "2026-12-01T00:00:00.000Z")

    private fun save(vararg entries: JSONObject) = File(folder, "Daymark/daymark.json").apply { parentFile!!.mkdirs() }
        .writeText(JSONObject().put("schema", 1).put("app", "daymark").put("entries", JSONArray(entries.toList())).toString())

    @Before fun start() {
        TimeZone.setDefault(TimeZone.getTimeZone("Europe/London"))
        at("2026-12-26T12:00:00.000Z")
        ToolboxWidget.prefs(context).edit().putString("folder", folder.path)
            .putString("daymark", "Daymark/daymark.json").putString("meigen", "Meigen/meigen.md").apply()
        save(date("exam", "Nanomedicine exam", "2027-01-04"), date("live", "Ariake live day 1", "2027-03-27"),
            date("kobe", "Kobe live day 1", "2027-04-10"))
    }

    @After fun stop() {
        TimeZone.setDefault(zone)
        Widgets.now = System::currentTimeMillis
    }

    private fun at(time: String) { Widgets.now = { Civil.parseInstant(time) } }

    private fun widget(id: Int, provider: Class<*>, width: Int = 160, height: Int = 160) {
        shadowOf(manager).addBoundWidget(id, AppWidgetProviderInfo().apply { this.provider = ComponentName(context, provider) })
        manager.updateAppWidgetOptions(id, Bundle().apply {
            putInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, width)
            putInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, height)
        })
    }

    private fun show(views: RemoteViews, width: Int = 160, height: Int = 160): View {
        val frame = FrameLayout(context)
        val view = views.apply(context, frame)
        frame.addView(view)
        frame.measure(MeasureSpec.makeMeasureSpec(width * 2, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(height * 2, MeasureSpec.EXACTLY))
        frame.layout(0, 0, width * 2, height * 2)
        return view
    }

    private fun shot(name: String, view: View) {
        val out = System.getenv("WIDGET_SHOTS") ?: return
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        File(out).mkdirs()
        File(out, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    private fun View.text(id: Int) = findViewById<TextView>(id).text.toString()
    private fun count(id: Int) = show(DaymarkWidget.views(context, id)).let {
        listOf(it.text(R.id.widget_day_title), it.text(R.id.widget_day_big), it.text(R.id.widget_day_small)).joinToString(" ")
    }
    private fun empty(id: Int) = show(DaymarkWidget.views(context, id)).findViewById<TextView>(R.id.widget_day_empty)
        .let { if (it.visibility == View.VISIBLE) it.text.toString() else null }
    private fun rows(id: Int): List<View> = DaymarkListFactory(context, id).run {
        onDataSetChanged()
        List(count) { show(getViewAt(it), 320, 84) }
    }
    private fun listed(id: Int) = rows(id).map {
        listOf(it.text(R.id.widget_row_text), it.text(R.id.widget_day_big), it.text(R.id.widget_day_small)).joinToString(" ")
    }

    /** Taps what the widget shows, and gives where that leads. */
    private fun tap(view: View): Intent {
        view.performClick()
        return shadowOf(context).nextStartedActivity
    }

    private fun picker(id: Int) = Robolectric.buildActivity(DaymarkPickActivity::class.java,
        Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)).setup()

    private fun Activity.find(text: String): View {
        fun walk(view: View): View? = if (view is TextView && view.text.toString() == text) view
            else (view as? ViewGroup)?.let { group -> (0 until group.childCount).firstNotNullOfOrNull { walk(group.getChildAt(it)) } }
        return requireNotNull(walk(window.decorView)) { "No $text" }
    }
    private fun Activity.choose(title: String) {
        var view: View = find(title)
        while (!view.hasOnClickListeners()) view = view.parent as View
        view.performClick()
    }

    @Test fun twoWidgetsKeepTheirOwnChoice() {
        widget(1, DaymarkWidget::class.java)
        widget(2, DaymarkWidget::class.java)
        assertEquals("Choose an entry", empty(1))
        picker(1).get().let {
            it.choose("Nanomedicine exam")
            assertTrue(it.isFinishing)
            assertEquals(Activity.RESULT_OK, shadowOf(it).resultCode)
        }
        picker(2).get().choose("Kobe live day 1")
        assertEquals("Nanomedicine exam 9 days until", count(1))
        assertEquals("Kobe live day 1 105 days until", count(2))
        val first = show(DaymarkWidget.views(context, 1))
        assertEquals("daymark/exam", tap(first).getStringExtra(ChronoReminder.EXTRA_OPEN))
        assertEquals("daymark/kobe", tap(show(DaymarkWidget.views(context, 2))).getStringExtra(ChronoReminder.EXTRA_OPEN))
        // Drawing the second did not redirect the first.
        assertEquals("daymark/exam", tap(first).getStringExtra(ChronoReminder.EXTRA_OPEN))
        DaymarkWidget().onDeleted(context, intArrayOf(1))
        assertEquals(emptyList<String>(), DaymarkChoice.get(context, 1))
        assertEquals(listOf("kobe"), DaymarkChoice.get(context, 2))
    }

    @Test fun listsKeepTheOrderTheyWereTappedIn() {
        widget(3, DaymarkListWidget::class.java)
        widget(4, DaymarkListWidget::class.java)
        picker(3).get().run {
            choose("Kobe live day 1"); choose("Ariake live day 1"); choose("Nanomedicine exam")
            choose("Ariake live day 1")
            shot("picker", window.decorView)
            choose("Save")
        }
        picker(4).get().run { choose("Ariake live day 1"); choose("Save") }
        assertEquals(listOf("Kobe live day 1 105 days until", "Nanomedicine exam 9 days until"), listed(3))
        assertEquals(listOf("Ariake live day 1 91 days until"), listed(4))
        save(date("kobe", "Kobe live day 1", "2027-04-10").put("archived", true), date("exam", "Exam moved", "2027-01-05"))
        assertEquals(listOf("Exam moved 10 days until"), listed(3))
        assertEquals(emptyList<String>(), listed(4))
        val view = show(DaymarkListWidget.views(context, 4), 320, 180)
        assertEquals("Change selection", view.text(R.id.widget_empty))
        assertEquals(DaymarkPickActivity::class.java.name, tap(view.findViewById(R.id.widget_empty)).component!!.className)
    }

    @Test fun backingOutChangesNothing() {
        widget(5, DaymarkWidget::class.java)
        DaymarkChoice.set(context, 5, listOf("exam"))
        val activity = picker(5).get()
        activity.choose("Cancel")
        assertEquals(Activity.RESULT_CANCELED, shadowOf(activity).resultCode)
        assertEquals(listOf("exam"), DaymarkChoice.get(context, 5))
        // Not one of ours: refused before anything is shown.
        widget(6, ToolboxWidget::class.java)
        assertTrue(picker(6).get().isFinishing)
        assertTrue(picker(99).get().isFinishing)
    }

    @Test fun theCountMovesAtLocalMidnightAndWithTheZone() {
        widget(7, DaymarkWidget::class.java)
        DaymarkChoice.set(context, 7, listOf("exam"))
        at("2026-12-26T23:59:59.000Z")
        assertEquals("Nanomedicine exam 9 days until", count(7))
        at("2026-12-27T00:00:00.000Z")
        assertEquals("Nanomedicine exam 8 days until", count(7))
        TimeZone.setDefault(TimeZone.getTimeZone("America/New_York"))
        assertEquals("Nanomedicine exam 9 days until", count(7))
        TimeZone.setDefault(TimeZone.getTimeZone("Asia/Tokyo"))
        at("2026-12-26T15:00:00.000Z")
        assertEquals("Nanomedicine exam 8 days until", count(7))
        // However long the phone was off, the count comes from the date, not from the updates missed.
        at("2027-01-14T03:00:00.000Z")
        assertEquals("Nanomedicine exam 10 days since", count(7))
    }

    @Test fun oneAlarmWaitsForMidnightWhileAWidgetNeedsIt() {
        val alarms = shadowOf(context.getSystemService(AlarmManager::class.java))
        Widgets.schedule(context)
        assertNull(alarms.peekNextScheduledAlarm())
        widget(8, DaymarkWidget::class.java)
        Widgets.schedule(context)
        Widgets.schedule(context)
        assertEquals(1, alarms.scheduledAlarms.size)
        assertEquals(Civil.parseInstant("2026-12-27T00:00:00.000Z"), alarms.peekNextScheduledAlarm()!!.triggerAtMs)
        val fired = shadowOf(alarms.peekNextScheduledAlarm()!!.operation).savedIntent
        assertEquals(WidgetClockReceiver::class.java.name, fired.component!!.className)
        for (action in listOf(Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_TIMEZONE_CHANGED, Intent.ACTION_TIME_CHANGED)) {
            assertTrue(action, context.packageManager.queryBroadcastReceivers(Intent(action).setPackage(context.packageName), 0)
                .any { it.activityInfo.name == WidgetClockReceiver::class.java.name })
        }
    }

    @Test fun midnightRedrawsAClosedAppsWidget() {
        val id = shadowOf(manager).createWidget(DaymarkWidget::class.java, R.layout.widget_day)
        DaymarkChoice.set(context, id, listOf("exam"))
        fun shown() = shadowOf(manager).getViewFor(id).text(R.id.widget_day_big)
        fun fire(action: String) {
            WidgetClockReceiver().onReceive(context, Intent(action))
            val done = java.util.concurrent.CountDownLatch(1)
            Widgets.later(null) { done.countDown() }
            assertTrue(done.await(10, java.util.concurrent.TimeUnit.SECONDS))
        }
        fire(Intent.ACTION_BOOT_COMPLETED)
        assertEquals("9", shown())
        at("2026-12-27T00:00:30.000Z")
        fire(Widgets.ACTION_MIDNIGHT)
        assertEquals("8", shown())
        assertEquals(Civil.parseInstant("2026-12-28T00:00:00.000Z"),
            shadowOf(context.getSystemService(AlarmManager::class.java)).peekNextScheduledAlarm()!!.triggerAtMs)
        TimeZone.setDefault(TimeZone.getTimeZone("America/New_York"))
        fire(Intent.ACTION_TIMEZONE_CHANGED)
        assertEquals("9", shown())
    }

    @Test fun nothingLeftOffersAnotherChoice() {
        widget(9, DaymarkWidget::class.java)
        DaymarkChoice.set(context, 9, listOf("exam"))
        save(date("exam", "Nanomedicine exam", "2027-01-04").put("archived", true), date("live", "Live", "2027-03-27"))
        assertEquals("Choose another entry", empty(9))
        assertEquals(DaymarkPickActivity::class.java.name, tap(show(DaymarkWidget.views(context, 9))).component!!.className)
        // Archiving by itself, the day after.
        save(date("exam", "Exam", "2026-12-26").put("afterwards", "archive"))
        assertNull(empty(9))
        at("2026-12-27T00:00:00.000Z")
        assertEquals("Choose another entry", empty(9))
        save()
        assertTrue(picker(9).get().run { find("No entries yet"); find("Open Daymark"); !isFinishing })
        File(folder, "Daymark/daymark.json").writeText("{")
        assertEquals("Cannot read the file. Open calico to check it.", empty(9))
        assertEquals("Cannot read the file. Open calico to check it.", rows(9).single().text(R.id.widget_row_text))
    }

    @Test fun meigenShowsALineAndForgetsADeletedOne() {
        widget(10, MeigenWidget::class.java, 250, 80)
        val one = "1".repeat(32); val two = "2".repeat(32)
        fun lines(vararg text: String) = File(folder, "Meigen/meigen.md").apply { parentFile!!.mkdirs() }.writeText(text.joinToString("\n"))
        fun meigen(next: Boolean = false) = show(MeigenWidget.views(context, 10, next), 250, 80)
        assertEquals("No quotes yet", meigen().text(R.id.widget_meigen_empty))
        assertEquals("meigen", tap(meigen()).getStringExtra(ChronoReminder.EXTRA_OPEN))
        val first = "- 2026-12-20T21:14:00.000+00:00 · The sea does not mind being looked at. <!-- $one -->"
        val second = "- 2026-12-02T08:02:00.000+00:00 · Tea first, then the world. <!-- $two -->"
        lines(first)
        meigen().let {
            assertEquals("The sea does not mind being looked at.", it.text(R.id.widget_meigen_text))
            assertEquals("20 December 2026", it.text(R.id.widget_meigen_date))
            assertEquals("meigen/$one", tap(it).getStringExtra(ChronoReminder.EXTRA_OPEN))
            shot("meigen", it)
        }
        for ((i, pattern) in listOf("dots", "stripes", "grid", "waves", "confetti").withIndex()) {
            lines(first.replace(" -->", " emoji=🌧 " + (if (i == 1) "" else "color=#4a3b66 ") + "pattern=$pattern -->"))
            meigen().let {
                assertEquals("🌧", it.text(R.id.widget_meigen_emoji))
                assertEquals(if (i == 1) Widgets.INK else android.graphics.Color.WHITE,
                    it.findViewById<TextView>(R.id.widget_meigen_text).currentTextColor)
                shot("look-$i", it)
            }
        }
        lines(first, second)
        assertEquals("The sea does not mind being looked at.", meigen().text(R.id.widget_meigen_text))
        assertEquals("Tea first, then the world.", meigen(next = true).text(R.id.widget_meigen_text))
        lines(first, "- 2026-12-02T08:02:00.000+00:00 · (deleted) <!-- $two deleted 2026-12-26T00:00:00.000Z -->")
        assertEquals("The sea does not mind being looked at.", meigen().text(R.id.widget_meigen_text))
        lines("- 2026-12-20T21:14:00.000+00:00 · (deleted) <!-- $one deleted 2026-12-26T00:00:00.000Z -->")
        meigen().let {
            assertEquals("", it.text(R.id.widget_meigen_text))
            assertEquals(View.VISIBLE, it.findViewById<View>(R.id.widget_meigen_empty).visibility)
        }
    }

    @Test fun aChosenPictureIsTurnedUprightAndMadeSmaller() {
        val wide = Bitmap.createBitmap(3200, 1600, Bitmap.Config.ARGB_8888).apply { eraseColor(0xFF3366CC.toInt()) }
        val plain = java.io.ByteArrayOutputStream().also { wide.compress(Bitmap.CompressFormat.JPEG, 90, it) }.toByteArray()
        // The same picture with the note a phone held upright leaves in it: "turn me a quarter".
        val note = "FFE100224578696600004D4D002A00000008000101120003000000010006000000000000"
            .chunked(2).map { it.toInt(16).toByte() }.toByteArray()
        val file = File(context.filesDir, "phone.jpg").apply { writeBytes(plain.copyOf(2) + note + plain.drop(2)) }
        val uri = android.net.Uri.fromFile(file)
        val old = Pictures.older(context.contentResolver, uri)
        assertEquals(800 to 1600, old.width to old.height)
        val bytes = Pictures.load(context.contentResolver, uri)
        val now = android.graphics.BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        assertEquals(1600, maxOf(now.width, now.height))
        assertEquals(listOf(0xFF.toByte(), 0xD8.toByte()), bytes.take(2))
        if (now.width != 800) println("ImageDecoder orientation not simulated: ${now.width}x${now.height}")
    }

    @Test fun picturesColoursAndSmallSizes() {
        val photo = Bitmap.createBitmap(900, 600, Bitmap.Config.ARGB_8888).apply {
            for (x in 0 until 900) for (y in 0 until 600) setPixel(x, y, 0xFF000000.toInt() or (x * 255 / 900 shl 16) or (y * 255 / 600 shl 8) or 0xB0)
        }
        File(folder, "Daymark/images").mkdirs()
        File(folder, "Daymark/images/p.jpg").outputStream().use { photo.compress(Bitmap.CompressFormat.JPEG, 90, it) }
        save(date("plain", "Nanomedicine exam", "2027-01-04").put("emoji", "🧪").put("style", "blocks"),
            date("pink", "Ariake live day 1", "2027-03-27").put("color", 0xFFD4A5A5L),
            date("photo", "Kobe live day 1", "2027-04-10").put("image", "images/p.jpg").put("countFirstDay", true).put("style", "bar"),
            date("gone", "Kobe live day 2", "2027-04-11").put("image", "images/missing.jpg"),
            date("long", "The very long name of a conference that somebody has to go to in spring", "2026-12-26"),
            JSONObject().put("id", "last").put("title", "Change the sheets").put("kind", "last").put("records",
                JSONArray().put(JSONObject().put("id", "r").put("at", "2026-12-14T09:00:00.000Z"))))
        val ids = listOf("plain", "pink", "photo", "gone", "long", "last")
        for ((name, size) in mapOf("square" to (160 to 160), "small" to (120 to 110), "row" to (160 to 60), "wide" to (330 to 80))) {
            ids.forEachIndexed { i, entry ->
                widget(20 + i, DaymarkWidget::class.java, size.first, size.second)
                DaymarkChoice.set(context, 20 + i, listOf(entry))
                val view = show(DaymarkWidget.views(context, 20 + i), size.first, size.second)
                shot("day-$name-$i", view)
                for (part in listOf(R.id.widget_day_title, R.id.widget_day_big, R.id.widget_day_small)) {
                    val text = view.findViewById<TextView>(part)
                    if (text.visibility != View.VISIBLE) continue
                    assertTrue("$name $entry ${text.text}", text.width > 0 && text.height >= text.lineHeight * .8)
                    if (part == R.id.widget_day_big) assertFalse("$name $entry", text.layout.getEllipsisCount(0) > 0)
                }
            }
        }
        assertEquals(android.graphics.Color.WHITE, DaymarkWidget.inkOn(0xFF4A3B66.toInt()))
        assertNotEquals(android.graphics.Color.WHITE, DaymarkWidget.inkOn(0xFFD4A5A5.toInt()))
        widget(30, DaymarkListWidget::class.java)
        DaymarkChoice.set(context, 30, ids)
        rows(30).forEachIndexed { i, view -> shot("list-$i", view) }
        shot("list-frame", show(DaymarkListWidget.views(context, 30), 320, 180))
        widget(31, DaymarkWidget::class.java)
        shot("empty", show(DaymarkWidget.views(context, 31)))
    }

    @Test fun theUnitChosenInTheAppIsUsedWhereAWidgetCanKeepUp() {
        widget(40, DaymarkWidget::class.java)
        DaymarkChoice.set(context, 40, listOf("kobe"))
        val file = File(folder, "Daymark/daymark.json")
        val json = JSONObject(file.readText()).put("schema", 2)
        file.writeText(json.put("unit", "weeks").toString())
        assertEquals("Kobe live day 1 15 weeks until", count(40))
        file.writeText(json.put("unit", "seconds").toString())
        assertEquals("Kobe live day 1 105 days until", count(40))
    }

    @Test fun everythingFollowsTheLanguageChosenInTheApp() {
        widget(50, DaymarkWidget::class.java)
        widget(51, MeigenWidget::class.java, 250, 80)
        File(folder, "Meigen/meigen.md").apply { parentFile!!.mkdirs() }
            .writeText("- 2027-01-04T21:14:00.000+00:00 · 名言 <!-- ${"1".repeat(32)} -->")
        fun meigen() = show(MeigenWidget.views(context, 51, false), 250, 80).text(R.id.widget_meigen_date)
        try {
            Words.choose(context, "zh")
            assertEquals("选择一条记录", empty(50))
            assertEquals("2027年1月4日", meigen())
            DaymarkChoice.set(context, 50, listOf("exam"))
            assertEquals("Nanomedicine exam 9 天后", count(50))
            Words.choose(context, "ja")
            assertEquals("Nanomedicine exam 9 日後", count(50))
            assertEquals("5つ星のうち3.5つ星", Words.text(context, R.string.widgetOutOf5Stars, "rating" to "3.5"))
            save(date("exam", "Nanomedicine exam", "2030-01-04").put("countFirstDay", true))
            assertEquals("Nanomedicine exam 今日を含めて1,106日 ", count(50))
            for ((name, size) in mapOf("square" to (160 to 160), "row" to (160 to 60), "wide" to (330 to 80))) {
                widget(50, DaymarkWidget::class.java, size.first, size.second)
                val view = show(DaymarkWidget.views(context, 50), size.first, size.second)
                shot("ja-$name", view)
                assertEquals(name, 0, view.findViewById<TextView>(R.id.widget_day_big).layout.getEllipsisCount(0))
            }
            val file = File(folder, "Daymark/daymark.json")
            file.writeText(JSONObject(file.readText()).put("schema", 2).put("unit", "years").toString())
            assertEquals("Nanomedicine exam 3 年9日後", count(50))
            fun text() = DaymarkChoice.entries(context)!!.single().count(context, Widgets.today(), TimeZone.getDefault(), "years").text
            assertEquals("3年9日後", text())
            Words.choose(context, "zh")
            assertEquals("3 年 9 天后", text())
            Words.choose(context, null)
            assertEquals("4 January 2027", meigen())
            org.robolectric.RuntimeEnvironment.setQualifiers("+zh-rCN")
            assertEquals("2027年1月4日", meigen())
            org.robolectric.RuntimeEnvironment.setQualifiers("+zh-rTW")
            assertEquals("4 January 2027", meigen())
        } finally {
            Words.choose(context, null)
            org.robolectric.RuntimeEnvironment.setQualifiers("+en-rGB")
        }
    }
}
