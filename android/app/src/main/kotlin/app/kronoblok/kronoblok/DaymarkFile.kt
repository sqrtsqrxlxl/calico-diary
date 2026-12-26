package app.kronoblok.kronoblok

import android.content.Context
import org.json.JSONObject
import java.util.TimeZone

/** Calendar dates as a count of days since 1 January 1970, so that a 23- or 25-hour day is still one day. */
object Civil {
    const val DAY = 86_400_000L
    private val months = listOf("January", "February", "March", "April", "May", "June", "July", "August",
        "September", "October", "November", "December")
    private val date = Regex("""^(\d{4})-(\d{2})-(\d{2})$""")
    private val instant = Regex("""^(\d{4}-\d{2}-\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,9}))?(?:Z|([+-])(\d{2}):(\d{2}))$""")

    fun day(year: Int, month: Int, day: Int): Int {
        val y = if (month <= 2) year - 1 else year
        val era = Math.floorDiv(y, 400)
        val ofEra = y - era * 400
        val ofYear = (153 * (month + (if (month > 2) -3 else 9)) + 2) / 5 + day - 1
        return era * 146097 + ofEra * 365 + ofEra / 4 - ofEra / 100 + ofYear - 719468
    }

    /** Year, month and day. */
    fun parts(day: Int): Triple<Int, Int, Int> {
        val z = day + 719468
        val era = Math.floorDiv(z, 146097)
        val ofEra = z - era * 146097
        val year = (ofEra - ofEra / 1460 + ofEra / 36524 - ofEra / 146096) / 365
        val ofYear = ofEra - (365 * year + year / 4 - year / 100)
        val m = (5 * ofYear + 2) / 153
        val month = if (m < 10) m + 3 else m - 9
        return Triple(year + era * 400 + (if (month <= 2) 1 else 0), month, ofYear - (153 * m + 2) / 5 + 1)
    }

    /** [day] of a month, or its last day when it is shorter. [month] may run past December. */
    fun inMonth(year: Int, month: Int, day: Int): Int {
        val y = year + Math.floorDiv(month - 1, 12)
        val m = Math.floorMod(month - 1, 12) + 1
        val first = day(y, m, 1)
        val next = if (m == 12) day(y + 1, 1, 1) else day(y, m + 1, 1)
        return first + minOf(day, next - first) - 1
    }

    fun parse(text: String): Int {
        val (y, m, d) = requireNotNull(date.find(text)) { "Invalid date" }.destructured
        val result = if (m.toInt() in 1..12) day(y.toInt(), m.toInt(), d.toInt()) else -1
        require(m.toInt() in 1..12 && parts(result) == Triple(y.toInt(), m.toInt(), d.toInt())) { "Invalid date" }
        return result
    }

    fun parseInstant(text: String): Long {
        val match = requireNotNull(instant.find(text)) { "Invalid time" }.groupValues
        val fraction = match[5].padEnd(3, '0').take(3).toLong()
        val offset = if (match[6].isEmpty()) 0 else (match[7].toLong() * 60 + match[8].toLong()) * (if (match[6] == "-") -1 else 1)
        return parse(match[1]) * DAY + ((match[2].toLong() * 60 + match[3].toLong() - offset) * 60 + match[4].toLong()) * 1000 + fraction
    }

    /** The local calendar date of an instant. */
    fun local(millis: Long, zone: TimeZone): Int = Math.floorDiv(millis + zone.getOffset(millis), DAY).toInt()

    /** "4 January 2027", as the app writes it. */
    fun label(day: Int): String = parts(day).let { (y, m, d) -> "$d ${months[m - 1]} $y" }
}

/** How far away a daymark is, in the same words as the app: "9" and "days until", or [text] as one phrase. */
data class DayCount(val big: String, val small: String = "", val text: String = if (small.isEmpty()) big else "$big $small") {
    /** [big] is words rather than a number, and needs the room. */
    val phrase: Boolean get() = small.isEmpty() && big.length > 6

    companion object {
        private fun number(n: Int) = "%,d".format(java.util.Locale.ROOT, n)

        private fun days(context: Context, n: Int, until: Boolean) = DayCount(number(n), Words.text(context, when {
            until -> if (n == 1) R.string.widgetDayLeft else R.string.widgetDaysLeft
            else -> if (n == 1) R.string.widgetDayAgo else R.string.widgetDaysAgo
        }), Words.text(context, if (until) R.string.daymarkDaysLeft else R.string.daymarkDaysAgo, "n" to n))

        /** A number and the unit after it, which Japanese writes without a space between. */
        private fun counted(context: Context, n: Int, unit: String): DayCount {
            val space = if (Words.context(context).getString(R.string.language) == "ja") "" else " "
            return DayCount(number(n), unit, number(n) + space + unit)
        }

        fun never(context: Context) = DayCount(Words.text(context, R.string.daymarkNoRecordYet))

        fun of(context: Context, offset: Int, countFirstDay: Boolean): DayCount {
            if (offset == 0) {
                val today = Words.text(context, R.string.commonToday)
                return if (!countFirstDay) DayCount(today)
                    else DayCount(today, Words.text(context, R.string.daymarkDay1), Words.text(context, R.string.daymarkTodayOne))
            }
            if (!countFirstDay) return days(context, Math.abs(offset), offset > 0)
            if (offset < 0) return DayCount(Words.text(context, R.string.daymarkOrdinal, "n" to 1 - offset))
            val text = Words.text(context, R.string.daymarkIncludingToday, "n" to offset + 1)
            val number = number(offset + 1)
            // Only where the number comes first can it stand apart from its words.
            return if (text.startsWith(number)) DayCount(number, text.removePrefix(number).trim(), text) else DayCount(text)
        }

        /** Whole weeks or years and the days left over. Less than one is in days. */
        fun long(context: Context, today: Int, day: Int, unit: String): DayCount {
            val until = day > today
            val from = minOf(today, day)
            val to = maxOf(today, day)
            if (unit == "weeks" && to - from >= 7) {
                val n = (to - from) / 7
                val days = (to - from) % 7
                return counted(context, n, Words.text(context, when {
                    days == 0 -> if (until) R.string.daymarkWeeksUntil else R.string.daymarkWeeksSince
                    else -> if (until) R.string.daymarkWeeksDaysUntil else R.string.daymarkWeeksDaysSince
                }, "n" to n, "days" to days))
            }
            if (unit == "years") {
                val (y, m, d) = Civil.parts(from)
                var years = Civil.parts(to).first - y
                if (Civil.inMonth(y + years, m, d) > to) years--
                if (years > 0) {
                    val days = to - Civil.inMonth(y + years, m, d)
                    return counted(context, years, Words.text(context, when {
                        days == 0 -> if (until) R.string.daymarkYearsUntil else R.string.daymarkYearsSince
                        else -> if (until) R.string.daymarkYearsDaysUntil else R.string.daymarkYearsDaysSince
                    }, "n" to years, "days" to days))
                }
            }
            return of(context, day - today, false)
        }
    }
}

/** The pastel shown for each dusty colour that cards were offered until 0.2.8, as in the app's model.dart. */
object CardColor {
    private val softened = mapOf(
        0xC98A6B to 0xFFDCBF,
        0xCFA66E to 0xFFF0BD,
        0xA3A67C to 0xE9F2C2,
        0x86A08A to 0xCFEECF,
        0x6F9A98 to 0xC6EEE7,
        0x7F93AD to 0xCDE4FA,
        0x9A88B0 to 0xD9D7FA,
        0xB08AA3 to 0xECD6F6,
        0xD4A5A5 to 0xFBD3E0,
        0xB87D6D to 0xFFD0C2,
        0x8A5A72 to 0xECD6F6,
    )

    fun of(saved: Int): Int = softened[saved and 0xFFFFFF]?.let { it or 0xFF000000.toInt() } ?: saved
}

/** One time something was done. Without [timed], only the day is known. */
class DaymarkRecord(val at: Long, val timed: Boolean)

/**
 * One entry of the Daymark file, with only what a widget shows. The app's Dart model is the full one; both are tested
 * against test/fixtures/daymark_counts.json.
 */
class DaymarkEntry(
    val id: String, val title: String, val emoji: String, val color: Int?, val image: String?, val createdAt: String,
    val style: String, private val archived: Boolean, private val date: Int?, private val resettable: Boolean,
    private val countFirstDay: Boolean, private val repeat: String, private val every: Int,
    private val weekdays: Set<Int>, private val afterwards: String, private val records: List<DaymarkRecord>,
) {
    private val repeats = !resettable && repeat != "none"

    fun isArchived(today: Int) =
        archived || (date != null && !resettable && repeat == "none" && afterwards == "archive" && today > date)

    /** Monday is 1. */
    private fun weekday(day: Int) = Math.floorMod(day + 3, 7) + 1

    /** The first day a repeating one falls on from [from] on, always worked out from the original date. */
    private fun next(from: Int): Int {
        val anchor = date!!
        if (repeat == "weekly") {
            val days = weekdays.ifEmpty { setOf(weekday(anchor)) }
            val monday = anchor + 1 - weekday(anchor)
            var day = maxOf(anchor, from)
            while (weekday(day) !in days || (day - monday) / 7 % every != 0) day++
            return day
        }
        if (from <= anchor) return anchor
        if (repeat == "daily") return anchor + (from - anchor + every - 1) / every * every
        val step = if (repeat == "monthly") every else 12 * every
        val (ay, am, ad) = Civil.parts(anchor)
        val (ty, tm, _) = Civil.parts(from)
        var steps = ((ty - ay) * 12 + tm - am) / step
        while (Civil.inMonth(ay, am + steps * step, ad) < from) steps++
        return Civil.inMonth(ay, am + steps * step, ad)
    }

    /** The time a repeating one came round before [day], or would have if the series had begun earlier. */
    private fun previous(day: Int): Int {
        val length = when (repeat) { "daily" -> every; "weekly" -> every * 7; "monthly" -> every * 31; else -> every * 366 }
        var found = next(maxOf(date!!, day - length - 1))
        if (found >= day) {
            val (y, m, d) = Civil.parts(day)
            return when (repeat) {
                "daily", "weekly" -> day - length
                "monthly" -> Civil.inMonth(y, m - every, d)
                else -> Civil.inMonth(y - every, m, d)
            }
        }
        while (true) {
            val later = next(found + 1)
            if (later >= day) return found
            found = later
        }
    }

    /** The day counted to or from, or null for something never done. */
    fun day(today: Int, zone: TimeZone): Int? = when {
        // Done on a clock ahead of the one here, where that day is still to come.
        date != null && resettable && date == today + 1 &&
            records.maxOfOrNull { it.at }?.let { it <= System.currentTimeMillis() && Civil.local(it, zone) == today } == true -> today
        date != null -> if (repeats) next(today) else date
        // Saved by 0.2.7, which kept only the records.
        else -> records.maxOfOrNull { it.at }?.let { minOf(today, Civil.local(it, zone)) }
    }

    /** Days until this, negative once past, or null for something never done. */
    fun offset(today: Int, zone: TimeZone): Int? = day(today, zone)?.minus(today)

    /** A widget is not redrawn every second, so anything shorter than a day is shown in days. */
    fun count(context: Context, today: Int, zone: TimeZone, unit: String = "days"): DayCount {
        val day = day(today, zone) ?: return DayCount.never(context)
        return if (unit == "weeks" || unit == "years") DayCount.long(context, today, day, unit)
            else DayCount.of(context, day - today, countFirstDay && !resettable)
    }

    /** Whether it belongs under "Coming up" rather than "Looking back". */
    fun ahead(today: Int, zone: TimeZone): Boolean =
        offset(today, zone)?.let { it > 0 || (it == 0 && !resettable) } ?: false

    /** The usual number of days between two times it was done. */
    private fun usual(): Int? {
        val sorted = records.sortedBy { it.at }
        if (sorted.size < 2) return null
        val total = sorted.zipWithNext { a, b ->
            val gap = b.at - a.at
            if (a.timed && b.timed) gap else Math.round(gap / 60_000 / 1440.0) * Civil.DAY
        }.sum()
        return Math.round(total / (sorted.size - 1) / 60_000 / 1440.0).toInt()
    }

    /** What the bar runs between, as the app has it. */
    fun span(today: Int, zone: TimeZone): Pair<Int, Int>? {
        val day = day(today, zone) ?: return null
        if (day > today || (!resettable && day == today)) {
            if (repeats) return previous(day) to day
            val made = try { Civil.local(Civil.parseInstant(createdAt), zone) } catch (_: IllegalArgumentException) { today }
            return minOf(made, today) to day
        }
        val length = (if (resettable) usual() else null) ?: milestone(today - day)
        return day to day + maxOf(1, length)
    }

    /** How many blocks are full, and how many there are. */
    fun blocks(today: Int, zone: TimeZone): Pair<Int, Int> {
        val (from, to) = span(today, zone) ?: return 0 to 10
        if (to <= from) return 1 to 1
        val total = minOf(20, to - from)
        return (today - from).coerceIn(0, to - from) * total / (to - from) to total
    }

    /** How full the bar is, by whole days. */
    fun progress(today: Int, zone: TimeZone): Float {
        val (from, to) = span(today, zone) ?: return 0f
        return if (to <= from) 1f else ((today - from) / (to - from).toFloat()).coerceIn(0f, 1f)
    }

    companion object {
        private fun JSONObject.text(key: String): String? = if (isNull(key)) null else getString(key)
        private fun <T> list(json: org.json.JSONArray?, read: org.json.JSONArray.(Int) -> T): List<T> =
            if (json == null) emptyList() else List(json.length()) { json.read(it) }

        private fun milestone(after: Int): Int =
            listOf(100, 200, 300, 500, 1000).firstOrNull { it > after } ?: ((after / 1000 + 1) * 1000)

        fun parse(json: JSONObject): DaymarkEntry = DaymarkEntry(
            id = json.getString("id"),
            title = json.getString("title"),
            emoji = json.text("emoji") ?: "",
            color = if (json.isNull("color")) null else CardColor.of(json.getLong("color").toInt()),
            image = json.text("image"),
            createdAt = json.text("createdAt") ?: "",
            style = json.text("style") ?: "number",
            archived = json.optBoolean("archived", false),
            date = json.text("date")?.let(Civil::parse),
            resettable = json.getString("kind") == "last",
            countFirstDay = json.optBoolean("countFirstDay", false),
            repeat = json.text("repeat") ?: "none",
            every = maxOf(1, json.optInt("every", 1)),
            weekdays = list(json.optJSONArray("weekdays")) { getInt(it) }.filter { it in 1..7 }.toSet(),
            afterwards = json.text("afterwards") ?: "count",
            records = list(json.optJSONArray("records")) { i ->
                getJSONObject(i).let { DaymarkRecord(Civil.parseInstant(it.getString("at")), it.optBoolean("timed", true)) }
            },
        )
    }
}

object DaymarkFile {
    fun parse(source: String): List<DaymarkEntry> {
        val json = JSONObject(source.removePrefix("\uFEFF"))
        check(json.getString("app") == "daymark" && json.getInt("schema") in 1..2) { "Unsupported Daymark file" }
        val entries = json.getJSONArray("entries")
        return (0 until entries.length()).map { DaymarkEntry.parse(entries.getJSONObject(it)) }
    }

    /** What the app shows its counts in. */
    fun unit(source: String): String = JSONObject(source.removePrefix("\uFEFF")).optString("unit", "days")

    /** What can be chosen, in the app's own order: the nearest first, then what is past. */
    fun active(entries: List<DaymarkEntry>, today: Int, zone: TimeZone): List<DaymarkEntry> {
        val (ahead, behind) = entries.filter { !it.isArchived(today) }.partition { it.ahead(today, zone) }
        return ahead.sortedWith(compareBy({ it.offset(today, zone) }, { it.createdAt })) + behind.sortedBy { it.createdAt }
    }

    /** The chosen entries in the order they were chosen, without any since archived or deleted. */
    fun chosen(entries: List<DaymarkEntry>, ids: List<String>, today: Int): List<DaymarkEntry> =
        ids.mapNotNull { id -> entries.find { it.id == id && !it.isArchived(today) } }
}

/** One saved line of the Meigen file. */
data class MeigenQuote(val id: String, val text: String, val day: Int, val emoji: String = "", val color: Int? = null,
    val pattern: String? = null)

object MeigenFile {
    private val line = Regex("""^- (\d{4}-\d{2}-\d{2})T\d{2}:\d{2}:\d{2}\.\d{3}[+-]\d{2}:\d{2} · (.*) <!-- ([a-f0-9]{32})(?: (edited|deleted) \S+)?((?: (?:emoji|color|pattern)=\S+)*) -->$""")
    private val field = Regex(""" (emoji|color|pattern)=(\S+)""")
    private val hex = Regex("^#[a-f0-9]{6}$")

    fun parse(source: String): List<MeigenQuote> = source.removePrefix("\uFEFF").split('\n').mapNotNull { raw ->
        val match = line.find(raw.removeSuffix("\r"))?.groupValues ?: return@mapNotNull null
        if (match[4] == "deleted") null
        else try {
            val look = field.findAll(match[5]).associate { it.groupValues[1] to it.groupValues[2] }
            MeigenQuote(match[3], match[2], Civil.parse(match[1]), look["emoji"] ?: "",
                look["color"]?.takeIf(hex::matches)?.let { CardColor.of(0xFF000000.toInt() or it.drop(1).toInt(16)) }, look["pattern"])
        } catch (_: IllegalArgumentException) { null }
    }

    /**
     * The line to show. The [current] one stays while it still exists, unless [next] asks for another, which is then a
     * different one whenever there is a choice.
     */
    fun pick(lines: List<MeigenQuote>, current: String?, next: Boolean): MeigenQuote? {
        val kept = lines.find { it.id == current }
        if (kept != null && !next) return kept
        return lines.filter { it.id != current }.randomOrNull() ?: kept
    }
}
