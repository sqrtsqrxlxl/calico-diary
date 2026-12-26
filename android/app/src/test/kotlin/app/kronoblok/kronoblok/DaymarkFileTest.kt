package app.kronoblok.kronoblok

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import java.io.File
import java.util.GregorianCalendar
import java.util.TimeZone

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class DaymarkFileTest {
    private val utc = TimeZone.getTimeZone("UTC")
    private val london = TimeZone.getTimeZone("Europe/London")

    @Test fun countsReadTheSameAsInTheApp() {
        val cases = JSONObject(File("../../test/fixtures/daymark_counts.json").readText()).getJSONArray("cases")
        for (i in 0 until cases.length()) {
            val row = cases.getJSONObject(i)
            val fields = row.getJSONObject("entry").put("id", "x").put("title", "x")
            if (!fields.has("createdAt")) fields.put("createdAt", "2026-01-01T00:00:00.000Z")
            fields.optJSONArray("records")?.let { list ->
                fields.put("records", JSONArray(List(list.length()) { JSONObject().put("id", "$it").put("at", list.getString(it)) }))
            }
            val entry = DaymarkEntry.parse(fields)
            val today = Civil.parse(row.getString("today"))
            assertEquals("$row", row.optBoolean("archived"), entry.isArchived(today))
            if (row.has("text")) assertEquals("$row", row.getString("text"),
                entry.count(RuntimeEnvironment.getApplication(), today, utc, row.optString("unit", "days")).text)
            row.optJSONArray("span")?.let {
                assertEquals("$row", Civil.parse(it.getString(0)) to Civil.parse(it.getString(1)), entry.span(today, utc))
            }
            row.optJSONArray("blocks")?.let {
                assertEquals("$row", it.getInt(0) to it.getInt(1), entry.blocks(today, utc))
            }
        }
    }

    @Test fun calendarDatesMatchJavasOwn() {
        val calendar = GregorianCalendar(utc).apply { timeInMillis = 0 }
        for (day in 0..60_000) {
            val (y, m, d) = Civil.parts(day)
            assertEquals(Triple(calendar.get(1), calendar.get(2) + 1, calendar.get(5)), Triple(y, m, d))
            assertEquals(day, Civil.day(y, m, d))
            calendar.add(5, 1)
        }
        for (bad in listOf("2027-02-29", "2027-13-01", "2027-00-10", "2027-1-1")) {
            assertThrows(IllegalArgumentException::class.java) { Civil.parse(bad) }
        }
    }

    @Test fun midnightIsTheLocalOneOnShortAndLongDays() {
        fun check(now: String, next: String) = assertEquals(Civil.parseInstant(next),
            Widgets.nextMidnight(Civil.parseInstant(now), london))
        check("2027-03-27T23:59:59.000Z", "2027-03-28T00:00:00.000Z")
        check("2027-03-28T00:00:00.000Z", "2027-03-28T23:00:00.000Z")
        check("2027-10-30T23:00:00.000Z", "2027-11-01T00:00:00.000Z")
        assertEquals("2027-03-28", Civil.local(Civil.parseInstant("2027-03-28T22:59:59.000Z"), london).let { d ->
            Civil.parts(d).let { "%04d-%02d-%02d".format(it.first, it.second, it.third) } })
        assertEquals(Civil.parse("2027-03-29"), Civil.local(Civil.parseInstant("2027-03-28T23:00:00.000Z"), london))
    }

    @Test fun aDeletedOrArchivedChoiceIsSkippedAndTheOrderKept() {
        fun entry(id: String, archived: Boolean = false) = DaymarkEntry.parse(JSONObject()
            .put("id", id).put("title", id).put("kind", "date").put("date", "2027-01-04").put("archived", archived))
        val entries = listOf(entry("a"), entry("b", true), entry("c"))
        assertEquals(listOf("c", "a"), DaymarkFile.chosen(entries, listOf("c", "gone", "b", "a"), 0).map { it.id })
    }

    @Test fun aResetMadeOnAClockAheadIsTodayRatherThanTomorrow() {
        val now = System.currentTimeMillis()
        val today = Civil.local(now, utc)
        fun entry(day: Int, at: Long) = DaymarkEntry.parse(JSONObject()
            .put("id", "a").put("title", "a").put("kind", "last")
            .put("date", Civil.parts(day).let { "%04d-%02d-%02d".format(it.first, it.second, it.third) })
            .put("records", JSONArray().put(JSONObject().put("id", "r").put("at", java.time.Instant.ofEpochMilli(at).toString()))))
        assertEquals(today, entry(today + 1, now).day(today, utc))
        assertEquals(today, entry(today, now).day(today, utc))
        // One truly set for tomorrow stays there.
        assertEquals(today + 1, entry(today + 1, now + 86_400_000).day(today, utc))
    }

    @Test fun aLineStaysUntilItIsDeletedOrAnotherIsAskedFor() {
        val one = "1".repeat(32); val two = "2".repeat(32); val gone = "3".repeat(32)
        val lines = MeigenFile.parse("# Meigen\r\n\r\n" +
            "- 2026-12-26T00:30:00.000+09:00 · Tea · first <!-- $one -->\r\n" +
            "- 2026-12-25T09:00:00.000+00:00 · Second <!-- $two edited 2026-12-26T00:00:00.000Z -->\n" +
            "- 2026-12-24T09:00:00.000+00:00 · (deleted) <!-- $gone deleted 2026-12-26T00:00:00.000Z -->\nA note\n")
        assertEquals(listOf("Tea · first", "Second"), lines.map { it.text })
        assertEquals("26 December 2026", Civil.label(lines[0].day))
        assertEquals(one, MeigenFile.pick(lines, one, false)!!.id)
        repeat(20) { assertNotEquals(one, MeigenFile.pick(lines, one, true)!!.id) }
        assertEquals(two, MeigenFile.pick(lines.drop(1), one, false)!!.id)
        assertEquals(one, MeigenFile.pick(lines.take(1), one, true)!!.id)
        assertNull(MeigenFile.pick(emptyList(), one, false))
    }

    @Test fun aLineKeepsItsLook() {
        val id = "4".repeat(32)
        val line = MeigenFile.parse("- 2026-12-26T00:30:00.000+09:00 · Rain <!-- $id edited 2026-12-26T00:00:00.000Z " +
            "emoji=👩‍🔬 color=#d4a5a5 pattern=dots -->").single()
        assertEquals(MeigenQuote(id, "Rain", Civil.parse("2026-12-26"), "👩‍🔬", 0xFFFBD3E0.toInt(), "dots"), line)
    }
}
