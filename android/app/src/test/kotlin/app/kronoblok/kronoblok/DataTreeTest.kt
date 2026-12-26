package app.kronoblok.kronoblok

import android.app.Application
import android.net.Uri
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], application = Application::class)
class DataTreeTest {
    private fun document(name: String, modified: Long = 0, directory: Boolean = false) =
        DataTree.Document(name, Uri.parse("content://test/$name"), directory, modified)

    private val one = "0d5c61ff-d375-4811-b4ec-5401bbf40eec"
    private val two = "1d5c61ff-d375-4811-b4ec-5401bbf40eec"

    @Test
    fun aFileLeftAsideByAStoppedSaveIsFound() {
        val old = document(".tally.json.backup-$one", 1)
        val latest = document(".tally.json.backup-$two", 2)
        assertEquals(mapOf("tally.json" to latest), DataTree.interrupted(listOf(latest, old)))
        assertEquals(mapOf("tally.json" to latest), DataTree.interrupted(listOf(old, latest)))
    }

    @Test
    fun aFileThatIsStillThereIsLeftAlone() {
        val names = listOf("tally.json", ".tally.json.backup-$one", ".myapps-$one.tmp", ".notes.backup-mine", "backup")
        assertEquals(emptyMap<String, DataTree.Document>(), DataTree.interrupted(names.map { document(it) }))
        assertEquals(emptyMap<String, DataTree.Document>(),
            DataTree.interrupted(listOf(document(".a.backup-$one", directory = true))))
    }
}
