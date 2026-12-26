package app.kronoblok.kronoblok

import org.junit.Assert.assertEquals
import org.junit.Test

class ChronoReminderTest {
    private val hour = 3_600_000L

    @Test fun aLateReminderKeepsTheRhythm() {
        // Due at 4h, delivered 10 minutes late: the next is still at 8h.
        assertEquals(8 * hour, ChronoReminder.nextAfter(4 * hour, 4 * hour, 4 * hour + hour / 6))
        assertEquals(8 * hour, ChronoReminder.nextAfter(4 * hour, 4 * hour, 4 * hour))
    }

    @Test fun remindersMissedWhileThePhoneWasOffAreSkipped() {
        assertEquals(24 * hour, ChronoReminder.nextAfter(4 * hour, 4 * hour, 21 * hour))
    }

    @Test fun aReminderStillToComeIsKept() {
        assertEquals(4 * hour, ChronoReminder.nextAfter(4 * hour, 4 * hour, hour))
    }

    @Test fun aClockSetBackDoesNotSilenceIt() {
        assertEquals(5 * hour, ChronoReminder.nextAfter(9000 * hour, 4 * hour, hour))
    }
}
