package app.kronoblok.kronoblok

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.graphics.Typeface
import android.os.Bundle
import android.text.InputType
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast

/**
 * The small window the home-screen widget opens: either "add a task" to the list or folder it shows, or a picker
 * for which list or folder it shows. It writes the tasks file directly, as the widget's tick does.
 */
class WidgetActionActivity : Activity() {
    companion object {
        const val ADD_TASK = "app.kronoblok.widget.ADD_TASK"
        const val PICK_FOLDER = "app.kronoblok.widget.PICK_FOLDER"
        private const val PRIMARY = 0xFF3B2F5C.toInt()
        private const val INK = 0xFF2A2140.toInt()
        private const val MUTED = 0xFF7D7491.toInt()
    }

    private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private lateinit var location: String
    private lateinit var path: String

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        val prefs = ToolboxWidget.prefs(this)
        val folder = prefs.getString("folder", null)
        val tasks = prefs.getString("tasks", null)
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID || folder == null || tasks == null) {
            close(Words.text(this, R.string.widgetTasksFirstOpen))
            return
        }
        location = folder
        path = tasks
        val source = try { DataTree(contentResolver).readFile(location, path) } catch (_: Exception) { null }
        if (source == null) {
            close(Words.text(this, R.string.widgetTheTasksFileCouldNotBe))
            return
        }
        val current = ToolboxWidget.folder(this, widgetId)?.takeIf { it in TaskFile.folders(source) }
            ?: TaskFile.defaultFolder(source)
        when (intent.action) {
            ADD_TASK -> showAdd(current ?: TaskFolder("My Day", emptyList()))
            PICK_FOLDER -> showPicker(TaskFile.folders(source), current)
            else -> finish()
        }
    }

    private fun close(message: String) {
        Toast.makeText(this, message, Toast.LENGTH_LONG).show()
        finish()
    }

    private fun dp(value: Int) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value.toFloat(),
        resources.displayMetrics).toInt()

    private fun card(title: String, subtitle: String?): LinearLayout {
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundResource(R.drawable.widget_dialog_background)
            setPadding(dp(24), dp(22), dp(24), dp(16))
        }
        card.addView(TextView(this).apply {
            text = title
            setTextColor(PRIMARY)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
            typeface = Typeface.DEFAULT_BOLD
        })
        if (subtitle != null) {
            card.addView(TextView(this).apply {
                text = subtitle
                setTextColor(MUTED)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                setPadding(0, dp(2), 0, 0)
            })
        }
        setContentView(card)
        return card
    }

    private fun button(label: String, filled: Boolean, onClick: () -> Unit) = TextView(this).apply {
        text = label
        gravity = Gravity.CENTER
        minHeight = dp(44)
        setPadding(dp(20), 0, dp(20), 0)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
        typeface = Typeface.DEFAULT_BOLD
        setTextColor(if (filled) 0xFFFFFFFF.toInt() else PRIMARY)
        if (filled) setBackgroundResource(R.drawable.widget_tab_on)
        isClickable = true
        isFocusable = true
        setOnClickListener { onClick() }
    }

    private fun showAdd(folder: TaskFolder) {
        val card = card(Words.text(this, R.string.widgetNewTask), Words.text(this, R.string.widgetAddTo, "folder" to folder.label))
        val field = EditText(this).apply {
            hint = Words.text(context, R.string.widgetWhatNeedsDoing)
            setHintTextColor(0xFFA59CB8.toInt())
            setTextColor(INK)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            setBackgroundResource(R.drawable.widget_field)
            setPadding(dp(16), dp(14), dp(16), dp(14))
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
            imeOptions = EditorInfo.IME_ACTION_DONE
            isSingleLine = true
        }
        card.addView(field, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(16) })
        val actions = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.END or Gravity.CENTER_VERTICAL
        }
        var saving = false
        fun submit() {
            val title = field.text.toString().trim()
            if (title.isEmpty() || saving) return
            saving = true
            Thread {
                val result = try {
                    val files = DataTree(contentResolver)
                    val source = files.readFile(location, path) ?: ""
                    val next = TaskFile.add(source, folder, title)
                    files.writeFile(location, path, source, next)
                    WeekendOutbox.note(this, location, path, source, next, sameOrder = false)
                    null
                } catch (_: Exception) {
                    Words.text(this, R.string.widgetCouldNotAddTheTaskOpen)
                }
                runOnUiThread {
                    if (result == null) {
                        ToolboxWidget.refresh(this)
                        finish()
                    } else {
                        saving = false
                        Toast.makeText(this, result, Toast.LENGTH_LONG).show()
                    }
                }
            }.start()
        }
        field.setOnEditorActionListener { _, action, event ->
            if (action == EditorInfo.IME_ACTION_DONE ||
                (event?.keyCode == KeyEvent.KEYCODE_ENTER && event.action == KeyEvent.ACTION_DOWN)) {
                submit(); true
            } else false
        }
        actions.addView(button(Words.text(this, R.string.commonCancel), false) { finish() })
        actions.addView(button(Words.text(this, R.string.commonAdd), true) { submit() },
            LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { marginStart = dp(8) })
        card.addView(actions, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(18) })
        field.requestFocus()
    }

    private fun showPicker(folders: List<TaskFolder>, current: TaskFolder?) {
        val card = card(Words.text(this, R.string.widgetShowOnTheWidget), Words.text(this, R.string.widgetAListOrAFolderInside))
        val options = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        if (folders.isEmpty()) {
            options.addView(TextView(this).apply {
                text = Words.text(context, R.string.widgetThisFileHasNoListsYet)
                setTextColor(MUTED)
            })
        }
        for (folder in folders) {
            val list = folder.headings.isEmpty()
            options.addView(TextView(this).apply {
                text = if (list) folder.list else folder.headings.last()
                setTextColor(if (list) PRIMARY else INK)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, if (list) 17f else 15f)
                typeface = if (list) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
                gravity = Gravity.CENTER_VERTICAL
                minHeight = dp(46)
                setPadding(dp(14 + 18 * folder.headings.size), 0, dp(14), 0)
                setBackgroundResource(R.drawable.widget_option)
                isSelected = folder == current
                if (folder == current) {
                    setCompoundDrawablesRelativeWithIntrinsicBounds(0, 0, R.drawable.widget_check_on, 0)
                }
                contentDescription = folder.label
                isClickable = true
                setOnClickListener {
                    ToolboxWidget.setFolder(this@WidgetActionActivity, widgetId, folder)
                    ToolboxWidget.refresh(this@WidgetActionActivity, widgetId)
                    finish()
                }
            }, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(2) })
        }
        val scroll = ScrollView(this).apply { addView(options) }
        card.addView(scroll, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply {
            topMargin = dp(14)
        })
        scroll.layoutParams.height = minOf(dp(48) * folders.size + dp(8), (resources.displayMetrics.heightPixels * .55).toInt())
        card.addView(button(Words.text(this, R.string.commonClose), false) { finish() }, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply {
            gravity = Gravity.END
            topMargin = dp(8)
        })
    }
}
