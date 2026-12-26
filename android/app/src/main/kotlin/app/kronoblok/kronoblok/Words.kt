package app.kronoblok.kronoblok

import android.content.Context
import android.content.res.Configuration
import android.icu.text.MessageFormat
import android.icu.util.ULocale
import java.util.Locale

/**
 * The widgets', dialogs' and notifications' text, in the language chosen in calico, or in the phone's when none is.
 * The text itself comes from lib/l10n through tools/make_android_strings.py.
 */
object Words {
    private const val LANGUAGE = "language"
    private val tags = mapOf("en" to "en-GB", "zh" to "zh-Hans", "ja" to "ja")

    /** Remembers what was chosen in the app; null follows the phone. */
    fun choose(context: Context, language: String?) =
        ToolboxWidget.prefs(context).edit().putString(LANGUAGE, language).apply()

    /** [context] with its resources in the chosen language. */
    fun context(context: Context): Context {
        val tag = tags[ToolboxWidget.prefs(context).getString(LANGUAGE, null)] ?: return context
        return context.createConfigurationContext(
            Configuration(context.resources.configuration).apply { setLocale(Locale.forLanguageTag(tag)) })
    }

    /** One message with its {placeholders} filled in. */
    fun text(context: Context, id: Int, vararg values: Pair<String, Any>): String {
        val words = context(context)
        val message = words.getString(id)
        if (values.isEmpty()) return message
        return MessageFormat(message, ULocale(words.getString(R.string.language))).format(mapOf(*values))
    }

    /** "4 January 2027" or "2027年1月4日", as the app writes it. */
    fun date(context: Context, day: Int): String =
        if (context(context).getString(R.string.language) == "en") Civil.label(day)
        else Civil.parts(day).let { (y, m, d) -> "${y}年${m}月${d}日" }
}
