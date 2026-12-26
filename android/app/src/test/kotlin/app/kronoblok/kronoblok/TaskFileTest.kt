package app.kronoblok.kronoblok

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TaskFileTest {
    private val file = listOf(
        "<Todo-List>",
        "",
        "My list",
        "",
        "===Later===",
        "[] Paint the shed",
        "",
        "===Personal projects===",
        "[] Build a kite",
        "  > Red and yellow",
        "",
        "---",
        "",
        "My Day",
        "[] Buy milk",
        "",
        "===Errands===",
        "[] Post letter",
        "",
    ).joinToString("\r\n")

    private val myDay = TaskFolder("My Day", emptyList())

    @Test
    fun myDayComesFirstAndIsTheDefault() {
        val folders = TaskFile.folders(file)
        assertEquals(myDay, folders.first())
        assertEquals(TaskFolder("My Day", listOf("Errands")), folders[1])
        assertEquals(myDay, TaskFile.defaultFolder(file))
        assertTrue(TaskFolder("My list", listOf("Personal projects")) in folders)
    }

    @Test
    fun rowsShowOnlyTheChosenFolder() {
        val titles = TaskFile.rows(file, myDay).filterIsInstance<WidgetRow.Task>().map { it.title }
        assertEquals(listOf("Buy milk", "Post letter"), titles)
        val projects = TaskFile.rows(file, TaskFolder("My list", listOf("Personal projects")))
        assertEquals(listOf("Build a kite"), projects.filterIsInstance<WidgetRow.Task>().map { it.title })
    }

    @Test
    fun addPutsTheTaskInTheFolderNotInASectionBelowIt() {
        val next = TaskFile.add(file, myDay, "Call Sam; today")
        assertTrue(next.contains("[] Buy milk\r\n[] Call Sam, today\r\n\r\n===Errands==="))
        val section = TaskFile.add(file, TaskFolder("My list", listOf("Personal projects")), "Fly it")
        assertTrue(section.contains("  > Red and yellow\r\n[] Fly it\r\n\r\n---"))
        val titles = TaskFile.rows(next, myDay).filterIsInstance<WidgetRow.Task>().map { it.title }
        assertEquals(listOf("Buy milk", "Call Sam, today", "Post letter"), titles)
    }

    @Test
    fun addWorksAtTheEndOfAFileWithoutANewline() {
        val next = TaskFile.add("My Day\n===Today===\n[] Tea", TaskFolder("My Day", listOf("Today")), "Cake")
        assertEquals("My Day\n===Today===\n[] Tea\n[] Cake\n", next)
        val empty = TaskFile.add("My Day\n", myDay, "First")
        assertEquals("My Day\n[] First\n", empty)
    }

    @Test fun aLineSeparatorInsideATitleStaysInIt() {
        assertEquals("[x] a\u2028b", TaskFile.check("[] a\u2028b"))
    }

    @Test fun textInAnotherEncodingIsRefusedRatherThanReplaced() {
        assertEquals("\uFEFF茶 ☕", decode("\uFEFF茶 ☕".toByteArray()))
        val gbk = byteArrayOf(0xC4.toByte(), 0xE3.toByte(), 0xBA.toByte(), 0xC3.toByte())
        org.junit.Assert.assertThrows(java.nio.charset.CharacterCodingException::class.java) { decode(gbk) }
    }
}
