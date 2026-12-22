package ir.noorzekr.app

import android.content.Context
import android.util.Xml
import org.json.JSONObject
import org.xmlpull.v1.XmlPullParser
import java.util.TreeMap

data class QuranChapter(
    val id: Int,
    val arabicName: String,
    val englishName: String,
    val transliteration: String,
    val versesCount: Int,
    val isMeccan: Boolean
)

data class QuranVerse(
    val surah: Int,
    val ayah: Int,
    val arabic: String,
    val persian: String?,
    val english: String?,
    val page: Int,
    val juz: Int,
    val hizb: Int
) {
    val key: String get() = "$surah:$ayah"
}

data class QuranBookmark(val surah: Int, val ayah: Int, val page: Int, val isPage: Boolean = false) {
    val key: String get() = if (isPage) "page:$page" else "$surah:$ayah"
}

class QuranRepository private constructor(context: Context) {
    private val appContext = context.applicationContext
    val chapters: List<QuranChapter>
    private val arabic = mutableMapOf<String, String>()
    private val persian = mutableMapOf<String, String>()
    private val english = mutableMapOf<String, String>()
    private val pageStarts = TreeMap<Int, Int>()
    private val juzStarts = TreeMap<Int, Int>()
    private val hizbStarts = TreeMap<Int, Int>()

    init {
        chapters = readChapters()
        readVerseMap("uthmani.json", arabic)
        readVerseMap("fa.json", persian)
        readVerseMap("en.json", english)
        readMetadata()
        require(chapters.size == 114) { "Quran metadata must contain 114 chapters" }
        require(chapters.sumOf { it.versesCount } == 6236) { "Quran metadata must contain 6,236 verses" }
        require(arabic.size == 6236) { "Arabic text must contain 6,236 verses" }
        require(persian.size == 6236) { "Persian translation must contain 6,236 verses" }
        require(english.size == 6236) { "English translation must contain 6,236 verses" }
        require(pageStarts.size == 604) { "Madinah metadata must contain 604 page boundaries" }
        require(juzStarts.size == 30) { "Quran metadata must contain 30 juz boundaries" }
        require(hizbStarts.size == 60) { "Quran metadata must contain 60 hizb boundaries" }
    }

    private fun readAsset(name: String): String =
        appContext.assets.open("quran/$name").bufferedReader(Charsets.UTF_8).use { it.readText() }

    private fun readChapters(): List<QuranChapter> {
        val root = JSONObject(readAsset("chapters.json"))
        val array = root.getJSONArray("chapters")
        return (0 until array.length()).map { i ->
            val item = array.getJSONObject(i)
            QuranChapter(
                id = item.getInt("id"),
                arabicName = item.getString("name"),
                englishName = item.getString("translation"),
                transliteration = item.getString("transliteration"),
                versesCount = item.getInt("total_verses"),
                isMeccan = item.getString("type") == "meccan"
            )
        }
    }

    private fun readVerseMap(file: String, destination: MutableMap<String, String>) {
        val root = JSONObject(readAsset(file))
        val keys = root.keys()
        while (keys.hasNext()) {
            val chapterKey = keys.next()
            val verses = root.getJSONArray(chapterKey)
            for (i in 0 until verses.length()) {
                val verse = verses.getJSONObject(i)
                val key = "${verse.getInt("chapter")}:${verse.getInt("verse")}"
                destination[key] = verse.getString("text")
            }
        }
    }

    private fun readMetadata() {
        val parser = Xml.newPullParser()
        appContext.assets.open("quran/quran-data.xml").use { input ->
            parser.setInput(input, "UTF-8")
            var event = parser.eventType
            var group = ""
            while (event != XmlPullParser.END_DOCUMENT) {
                when (event) {
                    XmlPullParser.START_TAG -> {
                        val tag = parser.name
                        if (tag in setOf("pages", "juzs", "hizbs")) group = tag
                        if (tag == "page" || tag == "juz" || tag == "hizb" || tag == "quarter") {
                            val index = parser.getAttributeValue(null, "index")?.toIntOrNull()
                            val surah = parser.getAttributeValue(null, "sura")?.toIntOrNull()
                            val ayah = parser.getAttributeValue(null, "aya")?.toIntOrNull()
                            if (index != null && surah != null && ayah != null) {
                                val key = surah * 1000 + ayah
                                when (group) {
                                    "pages" -> pageStarts[key] = index
                                    "juzs" -> juzStarts[key] = index
                                    "hizbs" -> if (tag == "quarter" && (index - 1) % 4 == 0) hizbStarts[key] = (index + 3) / 4
                                }
                            }
                        }
                    }
                    XmlPullParser.END_TAG -> if (parser.name in setOf("pages", "juzs", "hizbs")) group = ""
                }
                event = parser.next()
            }
        }
    }

    private fun sectionFor(starts: TreeMap<Int, Int>, key: Int, fallback: Int): Int =
        starts.floorEntry(key)?.value ?: fallback

    fun verse(surah: Int, ayah: Int): QuranVerse? {
        val key = "$surah:$ayah"
        val text = arabic[key] ?: return null
        val numericKey = surah * 1000 + ayah
        return QuranVerse(
            surah, ayah, text, persian[key], english[key],
            sectionFor(pageStarts, numericKey, 1),
            sectionFor(juzStarts, numericKey, 1),
            sectionFor(hizbStarts, numericKey, 1)
        )
    }

    fun page(number: Int): List<QuranVerse> {
        if (number !in 1..604) return emptyList()
        val start = pageStarts.entries.firstOrNull { it.value == number }?.key ?: return emptyList()
        val end = pageStarts.entries.firstOrNull { it.value == number + 1 }?.key ?: Int.MAX_VALUE
        val result = ArrayList<QuranVerse>()
        for (chapter in chapters) {
            for (ayah in 1..chapter.versesCount) {
                val key = chapter.id * 1000 + ayah
                if (key >= start && key < end) verse(chapter.id, ayah)?.let(result::add)
            }
        }
        return result
    }

    fun pageFor(surah: Int, ayah: Int): Int = verse(surah, ayah)?.page ?: 1

    fun startOfJuz(number: Int): Pair<Int, Int>? =
        juzStarts.entries.firstOrNull { it.value == number }?.key?.let { (it / 1000) to (it % 1000) }

    fun startOfHizb(number: Int): Pair<Int, Int>? =
        hizbStarts.entries.firstOrNull { it.value == number }?.key?.let { (it / 1000) to (it % 1000) }

    fun chapterName(surah: Int): String = chapters.getOrNull(surah - 1)?.arabicName.orEmpty()

    companion object {
        @Volatile private var instance: QuranRepository? = null
        fun get(context: Context): QuranRepository =
            instance ?: synchronized(this) {
                instance ?: QuranRepository(context).also { instance = it }
            }
    }
}
