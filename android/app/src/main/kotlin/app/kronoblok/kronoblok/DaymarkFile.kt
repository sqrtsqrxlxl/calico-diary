package app.kronoblok.kronoblok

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

/** How far away a daymark is, in the same words as the app: "9" and "days left". */
data class DayCount(val big: String, val small: String) {
    val text: String get() = when {
        small.isEmpty() -> big
        big == "Today" -> "$big · $small"
        else -> "$big $small"
    }

    companion object {
        private fun days(n: Int) = if (n == 1) "day" else "days"

        fun of(offset: Int, countFirstDay: Boolean): DayCount = when {
            offset == 0 -> DayCount("Today", if (countFirstDay) "day 1" else "")
            offset > 0 -> if (countFirstDay) DayCount("${offset + 1}", "days, counting today")
                else DayCount("$offset", "${days(offset)} left")
            else -> if (countFirstDay) DayCount("Day ${1 - offset}", "") else DayCount("${-offset}", "${days(-offset)} ago")
        }
    }
}

/**
 * One entry of the Daymark file, with only what a widget shows. The app's Dart model is the full one; both are tested
 * against test/fixtures/daymark_counts.json.
 */
class DaymarkEntry(
    val id: String, val title: String, val emoji: String, val color: Int?, val image: String?, val createdAt: String,
    private val archived: Boolean, private val date: Int?, private val countFirstDay: Boolean,
    private val repeat: String, private val afterwards: String, private val latest: Long?,
) {
    fun isArchived(today: Int) =
        archived || (date != null && repeat == "none" && afterwards == "archive" && today > date)

    /** The date to show: the chosen one, or the next time a repeating one comes round. */
    fun occurrence(today: Int): Int? {
        val anchor = date ?: return null
        if (repeat == "none" || anchor >= today) return anchor
        val step = if (repeat == "monthly") 1 else 12
        val (ay, am, ad) = Civil.parts(anchor)
        val (ty, tm, _) = Civil.parts(today)
        var steps = ((ty - ay) * 12 + tm - am) / step
        while (Civil.inMonth(ay, am + steps * step, ad) < today) steps++
        return Civil.inMonth(ay, am + steps * step, ad)
    }

    /** Days until this, negative once past, or null with nothing recorded yet. */
    fun offset(today: Int, zone: TimeZone): Int? =
        if (date != null) occurrence(today)!! - today
        else latest?.let { minOf(0, Civil.local(it, zone) - today) }

    fun count(today: Int, zone: TimeZone): DayCount =
        offset(today, zone)?.let { DayCount.of(it, date != null && countFirstDay) } ?: DayCount("Not yet", "")

    /** Whether it belongs under "Coming up" rather than "Looking back". */
    fun ahead(today: Int) = date != null && occurrence(today)!! >= today

    companion object {
        private fun JSONObject.text(key: String): String? = if (isNull(key)) null else getString(key)

        fun parse(json: JSONObject): DaymarkEntry {
            val records = json.optJSONArray("records")
            return DaymarkEntry(
                id = json.getString("id"),
                title = json.getString("title"),
                emoji = json.text("emoji") ?: "",
                color = if (json.isNull("color")) null else json.getLong("color").toInt(),
                image = json.text("image"),
                createdAt = json.text("createdAt") ?: "",
                archived = json.optBoolean("archived", false),
                date = if (json.getString("kind") == "date") Civil.parse(json.getString("date")) else null,
                countFirstDay = json.optBoolean("countFirstDay", false),
                repeat = json.text("repeat") ?: "none",
                afterwards = json.text("afterwards") ?: "count",
                latest = records?.let { list ->
                    (0 until list.length()).maxOfOrNull { Civil.parseInstant(list.getJSONObject(it).getString("at")) }
                },
            )
        }
    }
}

object DaymarkFile {
    fun parse(source: String): List<DaymarkEntry> {
        val json = JSONObject(source.removePrefix("\uFEFF"))
        check(json.getString("app") == "daymark" && json.getInt("schema") == 1) { "Unsupported Daymark file" }
        val entries = json.getJSONArray("entries")
        return (0 until entries.length()).map { DaymarkEntry.parse(entries.getJSONObject(it)) }
    }

    /** What can be chosen, in the app's own order: the nearest first, then what is past. */
    fun active(entries: List<DaymarkEntry>, today: Int, zone: TimeZone): List<DaymarkEntry> {
        val (ahead, behind) = entries.filter { !it.isArchived(today) }.partition { it.ahead(today) }
        return ahead.sortedWith(compareBy({ it.offset(today, zone) }, { it.createdAt })) + behind.sortedBy { it.createdAt }
    }

    /** The chosen entries in the order they were chosen, without any since archived or deleted. */
    fun chosen(entries: List<DaymarkEntry>, ids: List<String>, today: Int): List<DaymarkEntry> =
        ids.mapNotNull { id -> entries.find { it.id == id && !it.isArchived(today) } }
}

/** One saved line of the Meigen file. */
data class MeigenQuote(val id: String, val text: String, val day: Int)

object MeigenFile {
    private val line = Regex("""^- (\d{4}-\d{2}-\d{2})T\d{2}:\d{2}:\d{2}\.\d{3}[+-]\d{2}:\d{2} · (.*) <!-- ([a-f0-9]{32})(?: (edited|deleted) \S+)? -->$""")

    fun parse(source: String): List<MeigenQuote> = source.removePrefix("\uFEFF").split('\n').mapNotNull { raw ->
        val match = line.find(raw.removeSuffix("\r"))?.groupValues ?: return@mapNotNull null
        if (match[4] == "deleted") null
        else try { MeigenQuote(match[3], match[2], Civil.parse(match[1])) } catch (_: IllegalArgumentException) { null }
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
