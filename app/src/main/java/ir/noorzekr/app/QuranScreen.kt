package ir.noorzekr.app

import android.content.SharedPreferences
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Bookmark
import androidx.compose.material.icons.rounded.BookmarkBorder
import androidx.compose.material.icons.rounded.ChevronLeft
import androidx.compose.material.icons.rounded.ChevronRight
import androidx.compose.material.icons.rounded.MenuBook
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray

@Composable
fun QuranScreen(
    language: String,
    prefs: SharedPreferences,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    var repository by remember { mutableStateOf<QuranRepository?>(null) }
    var loadError by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(Unit) {
        runCatching { withContext(Dispatchers.IO) { QuranRepository.get(context) } }
            .onSuccess { repository = it }
            .onFailure { loadError = it.message ?: "Quran data could not be loaded" }
    }

    var currentPage by remember { mutableIntStateOf(prefs.getInt("quran_last_page", 1).coerceIn(1, 604)) }
    var currentSurah by remember { mutableIntStateOf(prefs.getInt("quran_last_surah", 1).coerceIn(1, 114)) }
    var currentAyah by remember { mutableIntStateOf(prefs.getInt("quran_last_ayah", 1).coerceAtLeast(1)) }
    var showSurahs by remember { mutableStateOf(false) }
    var showJump by remember { mutableStateOf(false) }
    var showBookmarks by remember { mutableStateOf(false) }
    var search by remember { mutableStateOf("") }
    var jumpSurah by remember { mutableStateOf(currentSurah.toString()) }
    var jumpAyah by remember { mutableStateOf(currentAyah.toString()) }
    var jumpPage by remember { mutableStateOf(currentPage.toString()) }
    var jumpJuz by remember { mutableStateOf("") }
    var jumpHizb by remember { mutableStateOf("") }
    val listState = rememberLazyListState()
    var bookmarks by remember { mutableStateOf(readQuranBookmarks(prefs)) }
    val verses = remember(repository, currentPage) { repository?.page(currentPage).orEmpty() }
    LaunchedEffect(repository, currentPage, currentSurah, currentAyah) {
        val targetIndex = verses.indexOfFirst { it.surah == currentSurah && it.ayah == currentAyah }
        if (targetIndex >= 0) listState.scrollToItem(targetIndex)
    }
    LaunchedEffect(listState, verses, currentPage) {
        snapshotFlow { listState.firstVisibleItemIndex }.collect { index ->
            verses.getOrNull(index)?.let { visible ->
                prefs.edit().putInt("quran_last_surah", visible.surah)
                    .putInt("quran_last_ayah", visible.ayah)
                    .putInt("quran_last_page", currentPage).apply()
            }
        }
    }
    val scheme = MaterialTheme.colorScheme
    val isArabicUi = language == "ar"
    val isPersianUi = language == "fa"
    val title = if (isArabicUi) "القرآن الكريم" else if (isPersianUi) "قرآن کریم" else "The Holy Quran"
    val currentChapter = repository?.chapters?.getOrNull(currentSurah - 1)
    val pageTitle = verses.firstOrNull()?.let { repository?.chapterName(it.surah) }.orEmpty()

    fun savePosition(surah: Int, ayah: Int, page: Int) {
        currentSurah = surah.coerceIn(1, 114)
        currentAyah = ayah.coerceAtLeast(1)
        currentPage = page.coerceIn(1, 604)
        prefs.edit()
            .putInt("quran_last_surah", currentSurah)
            .putInt("quran_last_ayah", currentAyah)
            .putInt("quran_last_page", currentPage)
            .apply()
    }

    Column(modifier.fillMaxSize()) {
        Row(
            Modifier.fillMaxWidth().padding(top = 8.dp, bottom = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(Modifier.weight(1f)) {
                Text(title, fontSize = 23.sp, fontWeight = FontWeight.Bold)
                Text(
                    if (isArabicUi) "قراءة المصحف" else if (isPersianUi) "مطالعه متن و ترجمه قرآن" else "Read the Quran",
                    fontSize = 11.sp, color = scheme.onSurface.copy(alpha = .62f)
                )
            }
            IconButton(onClick = { showSurahs = true; search = "" }) {
                Icon(Icons.Rounded.MenuBook, contentDescription = "Surahs")
            }
            IconButton(onClick = { showBookmarks = true }) {
                Icon(Icons.Rounded.Bookmark, contentDescription = "Bookmarks")
            }
            IconButton(onClick = {
                jumpSurah = currentSurah.toString()
                jumpAyah = currentAyah.toString()
                jumpPage = currentPage.toString()
                showJump = true
            }) {
                Icon(Icons.Rounded.Search, contentDescription = "Go to")
            }
        }

        if (repository == null) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                if (loadError == null) CircularProgressIndicator()
                else Text("خطا در بارگذاری داده‌های قرآن: $loadError", color = scheme.error)
            }
        } else {
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(22.dp),
                colors = CardDefaults.cardColors(containerColor = scheme.surface),
                border = BorderStroke(1.dp, scheme.primary.copy(alpha = .24f))
            ) {
                Column(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 12.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text(
                                if (isArabicUi) "الصفحة $currentPage من ٦٠٤"
                                else if (isPersianUi) "صفحه $currentPage از ۶۰۴"
                                else "Page $currentPage of 604",
                                color = scheme.primary, fontWeight = FontWeight.SemiBold, fontSize = 12.sp
                            )
                            Text(
                                if (verses.isNotEmpty()) {
                                    val first = verses.first()
                                    val last = verses.last()
                                    if (first.surah == last.surah) "${repository!!.chapterName(first.surah)} • ${first.ayah}–${last.ayah}"
                                    else "${repository!!.chapterName(first.surah)} • ${repository!!.chapterName(last.surah)}"
                                } else pageTitle,
                                fontSize = 13.sp, fontWeight = FontWeight.Bold
                            )
                        }
                        IconButton(onClick = {
                            val pageBookmark = QuranBookmark(verses.firstOrNull()?.surah ?: currentSurah, 0, currentPage, true)
                            bookmarks = if (bookmarks.any { it.key == pageBookmark.key }) bookmarks else bookmarks + pageBookmark
                            writeQuranBookmarks(prefs, bookmarks)
                        }) { Icon(Icons.Rounded.BookmarkBorder, contentDescription = "Bookmark page") }
                        TextButton(onClick = { showJump = true }) {
                            Text(if (isArabicUi) "انتقال" else if (isPersianUi) "رفتن" else "Go to")
                        }
                    }
                    Row(
                        Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        FilledTonalButton(
                            enabled = currentPage > 1,
                            onClick = {
                                val p = currentPage - 1
                                val first = repository!!.page(p).firstOrNull()
                                if (first != null) savePosition(first.surah, first.ayah, p) else currentPage = p
                            }
                        ) {
                            Icon(Icons.Rounded.ChevronLeft, null)
                            Text(if (isArabicUi) "السابق" else if (isPersianUi) "قبلی" else "Previous")
                        }
                        FilledTonalButton(
                            enabled = currentPage < 604,
                            onClick = {
                                val p = currentPage + 1
                                val first = repository!!.page(p).firstOrNull()
                                if (first != null) savePosition(first.surah, first.ayah, p) else currentPage = p
                            }
                        ) {
                            Text(if (isArabicUi) "التالي" else if (isPersianUi) "بعدی" else "Next")
                            Icon(Icons.Rounded.ChevronRight, null)
                        }
                    }
                }
            }

            Spacer(Modifier.height(10.dp))
            if (verses.isEmpty()) {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text("No verses found for this page", color = scheme.error)
                }
            } else {
                LazyColumn(
                    modifier = Modifier.weight(1f),
                    contentPadding = PaddingValues(bottom = 16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    items(verses, key = { it.key }) { verse ->
                        val saved = bookmarks.any { it.key == verse.key }
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(18.dp),
                            colors = CardDefaults.cardColors(containerColor = scheme.surface),
                            border = BorderStroke(1.dp, scheme.outlineVariant.copy(alpha = .55f))
                        ) {
                            Column(Modifier.fillMaxWidth().padding(16.dp)) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Surface(
                                        shape = CircleShape,
                                        color = scheme.primary.copy(alpha = .12f)
                                    ) {
                                        Text(
                                            "${verse.surah}:${verse.ayah}",
                                            modifier = Modifier.padding(horizontal = 9.dp, vertical = 5.dp),
                                            fontSize = 10.sp, color = scheme.primary, fontWeight = FontWeight.Bold
                                        )
                                    }
                                    Spacer(Modifier.weight(1f))
                                    IconButton(
                                        onClick = {
                                            bookmarks = if (saved) bookmarks.filterNot { it.key == verse.key }
                                            else bookmarks + QuranBookmark(verse.surah, verse.ayah, verse.page)
                                            writeQuranBookmarks(prefs, bookmarks)
                                        },
                                        modifier = Modifier.size(34.dp)
                                    ) {
                                        Icon(
                                            if (saved) Icons.Rounded.Bookmark else Icons.Rounded.BookmarkBorder,
                                            contentDescription = "Bookmark",
                                            tint = if (saved) scheme.primary else scheme.onSurfaceVariant
                                        )
                                    }
                                }
                                Spacer(Modifier.height(8.dp))
                                SelectionContainer {
                                Text(
                                    verse.arabic,
                                    modifier = Modifier.fillMaxWidth(),
                                    style = TextStyle(
                                        fontSize = 25.sp,
                                        lineHeight = 48.sp,
                                        textDirection = TextDirection.Rtl,
                                        platformStyle = PlatformTextStyle(includeFontPadding = false)
                                    ),
                                    textAlign = TextAlign.Right
                                )
                                }
                                if (language != "ar") {
                                    val translation = if (language == "fa") verse.persian else verse.english
                                    if (!translation.isNullOrBlank()) {
                                        Spacer(Modifier.height(10.dp))
                                        SelectionContainer {
                                        Text(
                                            translation,
                                            modifier = Modifier.fillMaxWidth(),
                                            style = TextStyle(
                                                fontSize = 14.sp,
                                                lineHeight = 25.sp,
                                                textDirection = if (language == "fa") TextDirection.Rtl else TextDirection.Ltr,
                                                platformStyle = PlatformTextStyle(includeFontPadding = false)
                                            ),
                                            textAlign = if (language == "fa") TextAlign.Right else TextAlign.Left,
                                            color = scheme.onSurface.copy(alpha = .82f)
                                        )
                                        }
                                    }
                                }
                                LaunchedEffect(verse.key) {
                                    if (verse.surah == currentSurah && verse.ayah == currentAyah) {
                                        // Current reading position is restored by page and verse keys.
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    if (showSurahs && repository != null) {
        AlertDialog(
            onDismissRequest = { showSurahs = false },
            title = { Text(if (isArabicUi) "السور" else if (isPersianUi) "فهرست سوره‌ها" else "Surahs") },
            text = {
                Column {
                    OutlinedTextField(
                        value = search, onValueChange = { search = it },
                        modifier = Modifier.fillMaxWidth(),
                        leadingIcon = { Icon(Icons.Rounded.Search, null) },
                        placeholder = { Text(if (isArabicUi) "بحث عن سورة" else if (isPersianUi) "جست‌وجوی سوره" else "Search surah") },
                        singleLine = true
                    )
                    Spacer(Modifier.height(8.dp))
                    LazyColumn(Modifier.heightIn(max = 420.dp)) {
                        items(repository!!.chapters.filter {
                            search.isBlank() || it.arabicName.contains(search, true) ||
                                it.englishName.contains(search, true) || it.transliteration.contains(search, true) ||
                                it.id.toString() == search
                        }) { chapter ->
                            ListItem(
                                headlineContent = { Text("${chapter.id}. ${chapter.arabicName}") },
                                supportingContent = {
                                    val name = if (language == "en") chapter.englishName else chapter.transliteration
                                    val revelation = if (chapter.isMeccan) {
                                        if (language == "en") "Meccan" else if (language == "ar") "مكية" else "مکی"
                                    } else {
                                        if (language == "en") "Medinan" else if (language == "ar") "مدنية" else "مدنی"
                                    }
                                    Text(
                                        "$name • ${chapter.versesCount} • $revelation",
                                        maxLines = 1, overflow = TextOverflow.Ellipsis
                                    )
                                },
                                modifier = Modifier.clickable {
                                    val page = repository!!.pageFor(chapter.id, 1)
                                    savePosition(chapter.id, 1, page)
                                    showSurahs = false
                                }
                            )
                        }
                    }
                }
            },
            confirmButton = { TextButton(onClick = { showSurahs = false }) { Text(if (language == "en") "Close" else "بستن") } }
        )
    }

    if (showJump && repository != null) {
        AlertDialog(
            onDismissRequest = { showJump = false },
            title = { Text(if (isArabicUi) "الانتقال إلى موضع" else if (isPersianUi) "رفتن به محل دلخواه" else "Go to location") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(
                        value = jumpPage, onValueChange = { jumpPage = it.filter(Char::isDigit).take(3) },
                        label = { Text(if (language == "en") "Page (1–604)" else "شماره صفحه (۱ تا ۶۰۴)") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), singleLine = true
                    )
                    OutlinedTextField(
                        value = jumpSurah, onValueChange = { jumpSurah = it.filter(Char::isDigit).take(3) },
                        label = { Text(if (language == "en") "Surah (1–114)" else "شماره سوره (۱ تا ۱۱۴)") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), singleLine = true
                    )
                    OutlinedTextField(
                        value = jumpAyah, onValueChange = { jumpAyah = it.filter(Char::isDigit).take(3) },
                        label = { Text(if (language == "en") "Ayah" else "شماره آیه") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), singleLine = true
                    )
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    val page = jumpPage.toIntOrNull()
                    val surah = jumpSurah.toIntOrNull()
                    val ayah = jumpAyah.toIntOrNull()
                    when {
                        page != null && page in 1..604 && jumpPage != currentPage.toString() -> {
                            val first = repository!!.page(page).firstOrNull()
                            if (first != null) savePosition(first.surah, first.ayah, page)
                        }
                        surah != null && ayah != null && repository!!.verse(surah, ayah) != null ->
                            savePosition(surah, ayah, repository!!.pageFor(surah, ayah))
                        page != null && page in 1..604 -> {
                            val first = repository!!.page(page).firstOrNull()
                            if (first != null) savePosition(first.surah, first.ayah, page)
                        }
                    }
                    showJump = false
                }) { Text(if (language == "en") "Go" else "برو") }
            },
            dismissButton = { TextButton(onClick = { showJump = false }) { Text(if (language == "en") "Cancel" else "انصراف") } }
        )
    }

    if (showBookmarks) {
        AlertDialog(
            onDismissRequest = { showBookmarks = false },
            title = { Text(if (language == "en") "Bookmarks" else if (language == "ar") "العلامات المرجعية" else "نشانک‌ها") },
            text = {
                if (bookmarks.isEmpty()) Text(if (language == "en") "No bookmarks yet." else "هنوز نشانکی ذخیره نشده است.")
                else LazyColumn(Modifier.heightIn(max = 420.dp)) {
                    items(bookmarks, key = { it.key }) { mark ->
                        ListItem(
                            headlineContent = { Text(if (mark.isPage) { if (language == "en") "Page ${mark.page}" else "صفحه ${mark.page}" } else "${repository?.chapterName(mark.surah)} • ${mark.surah}:${mark.ayah}") },
                            supportingContent = { Text(if (language == "en") "Page ${mark.page}" else "صفحه ${mark.page}") },
                            trailingContent = {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    TextButton(onClick = {
                                        if (mark.isPage) {
                                            val first = repository?.page(mark.page)?.firstOrNull()
                                            if (first != null) savePosition(first.surah, first.ayah, mark.page)
                                        } else {
                                            savePosition(mark.surah, mark.ayah, mark.page)
                                        }
                                        showBookmarks = false
                                    }) { Text(if (language == "en") "Open" else "بازکردن") }
                                    TextButton(onClick = {
                                        bookmarks = bookmarks.filterNot { it.key == mark.key }
                                        writeQuranBookmarks(prefs, bookmarks)
                                    }) { Text(if (language == "en") "Delete" else "حذف", color = scheme.error) }
                                }
                            }
                        )
                    }
                }
            },
            confirmButton = { TextButton(onClick = { showBookmarks = false }) { Text(if (language == "en") "Done" else "بستن") } }
        )
    }
}

private fun readQuranBookmarks(prefs: SharedPreferences): List<QuranBookmark> = runCatching {
    val array = JSONArray(prefs.getString("quran_bookmarks", "[]"))
    (0 until array.length()).mapNotNull { i ->
        val item = array.optJSONObject(i) ?: return@mapNotNull null
        QuranBookmark(item.optInt("surah"), item.optInt("ayah"), item.optInt("page"), item.optBoolean("isPage", false))
    }
}.getOrDefault(emptyList())

private fun writeQuranBookmarks(prefs: SharedPreferences, items: List<QuranBookmark>) {
    val array = JSONArray()
    items.forEach { array.put(org.json.JSONObject().put("surah", it.surah).put("ayah", it.ayah).put("page", it.page).put("isPage", it.isPage)) }
    prefs.edit().putString("quran_bookmarks", array.toString()).apply()
}
