package app.kronoblok.kronoblok

import android.app.Application
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import java.io.File

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], application = Application::class)
class WeekendOutboxTest {
    private val context = RuntimeEnvironment.getApplication()
    private val box = File(context.filesDir, "weekend")

    @Test fun nothingIsNotedUntilTheNewspaperIsOpened() {
        WeekendOutbox.note(context, "f", "t.txt", "a", "b", sameOrder = true)
        assertFalse(box.exists())
    }

    @Test fun aChangeIsNotedAsTheAppReadsIt() {
        WeekendOutbox.enable(context, true)
        WeekendOutbox.note(context, "content://f", "t.txt", "[] Tea", "[] Tea", sameOrder = true)
        WeekendOutbox.note(context, "content://f", "t.txt", "[] Tea", "[x] Tea", sameOrder = true, now = 1_798_306_890_123)
        val file = box.listFiles()!!.single()
        assertTrue(file.name, Regex("01798306890123000-[0-9a-f]{8}\\.json").matches(file.name))
        val note = JSONObject(file.readText())
        assertEquals("2026-12-26T17:41:30.123000Z", note.getString("atUtc"))
        assertEquals("PlainTasks", note.getString("app"))
        assertEquals("[x] Tea", note.getString("after"))
        val hint = note.getJSONObject("hint")
        assertTrue(hint.getBoolean("sameOrder"))
        assertTrue(hint.has("edited") && hint.isNull("edited"))
        assertEquals(0, hint.getJSONArray("removed").length())
        assertFalse(note.getBoolean("undo"))
    }
}
