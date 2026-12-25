package com.samaommy.iqra

import android.content.Context
import org.json.JSONObject
import java.util.Locale

/** Reads the language selected inside Flutter so Android-owned notifications match the app UI. */
internal object NativeStrings {
    private const val PREFS = "FlutterSharedPreferences"
    private const val STORE_KEY = "flutter.iqra-flutter-state"

    fun language(context: Context): String {
        val fallback = Locale.getDefault().language
        val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(STORE_KEY, null) ?: return fallback
        return try {
            val selected = JSONObject(raw).optString("appLanguage", fallback)
            if (selected == "fa" || selected == "ar" || selected == "en") selected else fallback
        } catch (_: Exception) {
            fallback
        }
    }

    fun text(context: Context, english: String, persian: String, arabic: String): String =
        when (language(context)) {
            "fa" -> persian
            "ar" -> arabic
            else -> english
        }
}
