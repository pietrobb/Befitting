package io.github.pietrobb.befitting

import android.content.Context
import android.content.res.Configuration
import java.util.Locale

/** Jazyk zvolený v appke. Upozornenia a widget sa kreslia aj vtedy, keď appka nebeží. */
object Language {
    private fun prefs(context: Context) = context.getSharedPreferences("language", Context.MODE_PRIVATE)

    fun save(context: Context, code: String) = prefs(context).edit().putString("code", code).apply()

    fun of(context: Context): Locale =
        prefs(context).getString("code", null)?.let(Locale::forLanguageTag) ?: Locale.getDefault()

    fun texts(context: Context): Context =
        context.createConfigurationContext(Configuration(context.resources.configuration).apply { setLocale(of(context)) })
}

fun Context.text(id: Int, vararg values: Any): String = Language.texts(this).getString(id, *values)
