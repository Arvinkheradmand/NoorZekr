import 'package:flutter/material.dart';
import 'l10n.dart';
import 'package:provider/provider.dart';

import '../core/achievements.dart';
import '../core/quran.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'discover/lists.dart';
import 'page_scaffold.dart';
import 'plan_screen.dart';
import 'reader.dart';
import 'review_screen.dart';
import 'study.dart';
import 'widgets.dart';

const _milestoneFa = <String, (String, String)>{
  'first': ('اولین صفحه', 'اولین صفحه قرآن را بخوانید'),
  'p50': ('پنجاه صفحه', '۵۰ صفحه قرآن بخوانید'),
  'p300': ('سیصد صفحه', '۳۰۰ صفحه قرآن بخوانید'),
  'khatam': ('ختم قرآن', 'کل قرآن را به پایان برسانید'),
  's3': ('سه روز پیاپی', 'سه روز پیاپی مطالعه کنید'),
  's7': ('یک هفته', 'هفت روز پیاپی مطالعه کنید'),
  's30': ('یک ماه', 'سی روز پیاپی مطالعه کنید'),
  'story10': ('دوستدار داستان‌ها', 'ده داستان بخوانید'),
  'story50': ('پژوهشگر سیره', 'پنجاه داستان بخوانید'),
  'mem10': ('حافظه‌یار', 'ده آیه را به‌عنوان حفظ‌شده علامت بزنید'),
  'mem100': ('صد آیه', 'صد آیه را به‌عنوان حفظ‌شده علامت بزنید'),
  'dhikr': ('یاد خدا', 'شمار ذکرها را به ۱۰۰۰ برسانید'),
  'salah1': ('هر پنج نماز', 'هر پنج نماز یک روز را ثبت کنید'),
  'salah7': ('نماز پیوسته', 'هر پنج نماز را هفت روز پیاپی ثبت کنید'),
  'quiz': ('ذهن پویا', 'در آزمون امتیاز ۹ یا بیشتر بگیرید'),
  'notes': ('یادداشت‌ها', 'برای پنج آیه یادداشت بنویسید'),
  'plan': ('برنامه‌ریزی', 'برنامه ختم قرآن را آغاز کنید'),
};
const _milestoneAr = <String, (String, String)>{
  'first': ('الصفحة الأولى', 'اقرأ صفحتك الأولى'),
  'p50': ('خمسون صفحة', 'اقرأ ٥٠ صفحة'),
  'p300': ('ثلاثمائة صفحة', 'اقرأ ٣٠٠ صفحة'),
  'khatam': ('ختم القرآن', 'أتمّ القرآن كاملًا'),
  's3': ('ثلاثة أيام متتالية', 'اقرأ ثلاثة أيام متتالية'),
  's7': ('أسبوع واحد', 'اقرأ سبعة أيام متتالية'),
  's30': ('شهر واحد', 'اقرأ ثلاثين يومًا متتاليًا'),
  'story10': ('محب القصص', 'اقرأ عشر قصص'),
  'story50': ('طالب السيرة', 'اقرأ خمسين قصة'),
  'mem10': ('حافظ', 'حدّد عشر آيات على أنها محفوظة'),
  'mem100': ('مئة آية', 'حدّد مئة آية على أنها محفوظة'),
  'dhikr': ('ذكر الله', 'بلغ بالذكر ١٠٠٠ مرة'),
  'salah1': ('الصلوات الخمس', 'سجّل الصلوات الخمس في يوم واحد'),
  'salah7': ('المحافظة على الصلاة', 'سجّل الصلوات الخمس سبعة أيام متتالية'),
  'quiz': ('ذهن متقد', 'احصل على ٩ درجات أو أكثر في الاختبار'),
  'notes': ('التأملات', 'اكتب ملاحظات لخمس آيات'),
  'plan': ('على خطة', 'ابدأ خطة ختم القرآن'),
};

String _milestoneText(Milestone milestone, String language, {required bool description}) {
  if (language == 'fa') return _milestoneFa[milestone.id]?.$1 == null ? (description ? milestone.how : milestone.title) : (description ? _milestoneFa[milestone.id]!.$2 : _milestoneFa[milestone.id]!.$1);
  if (language == 'ar') return _milestoneAr[milestone.id] == null ? (description ? milestone.how : milestone.title) : (description ? _milestoneAr[milestone.id]!.$2 : _milestoneAr[milestone.id]!.$1);
  return description ? milestone.how : milestone.title;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late int _tab = context.read<AppStore>().uiInt('libraryTab', 0);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppStore>();
    final bookmarks = s.bookmarks;
    final notes = s.notes.entries.toList();
    final memorised = s.memorised.toList()..sort((a, b) => VerseRef.parse(a).s != VerseRef.parse(b).s ? VerseRef.parse(a).s - VerseRef.parse(b).s : VerseRef.parse(a).a - VerseRef.parse(b).a);

    return LargePage(
      title: uiText(context, 'Library', 'کتابخانه', 'المكتبة'),
      subtitle: uiText(context, 'Your bookmarks, notes and progress', 'نشانک‌ها، یادداشت‌ها و میزان پیشرفت شما', 'إشاراتك المرجعية وملاحظاتك وتقدمك'),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Segmented(items: [uiText(context, 'Bookmarks', 'نشانک‌ها', 'الإشارات المرجعية'), uiText(context, 'Notes', 'یادداشت‌ها', 'الملاحظات'), uiText(context, 'Memorised', 'حفظ‌شده‌ها', 'المحفوظات'), uiText(context, 'Progress', 'پیشرفت', 'التقدم')], index: _tab, onChanged: (i) {
                setState(() => _tab = i);
                s.setUiInt('libraryTab', i);
              }),
            ),
          ),
        ),
        if (_tab == 0)
          bookmarks.isEmpty
              ? SliverFillRemaining(hasScrollBody: false, child: Empty(Icons.bookmark_border_rounded, uiText(context, 'No bookmarks yet', 'هنوز نشانکی ندارید', 'لا توجد إشارات مرجعية بعد'), uiText(context, 'Tap a verse and choose Bookmark to keep your place.', 'برای ذخیره جای مطالعه، روی یک آیه بزنید و «نشانک» را انتخاب کنید.', 'اضغط على آية واختر «إشارة مرجعية» لحفظ موضعك.')))
              : SliverList.builder(
                  itemCount: bookmarks.length,
                  itemBuilder: (context, i) => _verseRow(context, bookmarks[i], trailing: Icons.bookmark_rounded, onTrailing: () => s.toggleBookmark(bookmarks[i].s, bookmarks[i].a)),
                ),
        if (_tab == 1)
          notes.isEmpty
              ? SliverFillRemaining(hasScrollBody: false, child: Empty(Icons.edit_note_rounded, uiText(context, 'No notes yet', 'هنوز یادداشتی ندارید', 'لا توجد ملاحظات بعد'), uiText(context, 'Open a verse’s study panel and write what it means to you.', 'بخش مطالعه یک آیه را باز کنید و برداشت خود را بنویسید.', 'افتح لوحة دراسة الآية واكتب ما تعنيه لك.')))
              : SliverList.builder(
                  itemCount: notes.length,
                  itemBuilder: (context, i) {
                    final r = VerseRef.parse(notes[i].key);
                    return _verseRow(context, r, note: notes[i].value, onTap: () => showStudy(context, r.s, r.a, tab: 3));
                  },
                ),
        if (_tab == 2) ...[
          if (memorised.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Pressable(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReviewScreen())),
                  radius: 18,
                  hover: false,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: c.accent.withValues(alpha: c.dark ? 0.2 : 0.12), borderRadius: BorderRadius.circular(18)),
                    child: Row(children: [
                      Icon(Icons.psychology_rounded, color: c.accent, size: 30),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(uiText(context, 'Review what you know', 'مرور آموخته‌ها', 'راجع ما تعلمته'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text(uiText(context, '${s.dueReviews().length} due today · spaced over days and weeks', '${s.dueReviews().length} مورد برای مرور امروز · با فاصله‌های چندروزه و چند‌هفته‌ای', '${s.dueReviews().length} للمراجعة اليوم · على فترات تمتد لأيام وأسابيع'), style: TextStyle(color: c.textSecondary, fontSize: 13)),
                      ])),
                      Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                    ]),
                  ),
                ),
              ),
            ),
          memorised.isEmpty
              ? SliverFillRemaining(hasScrollBody: false, child: Empty(Icons.check_circle_outline_rounded, uiText(context, 'Nothing marked yet', 'هنوز آیه‌ای علامت‌گذاری نشده است', 'لم يتم تحديد أي آية بعد'), uiText(context, 'Mark verses you have memorised from the verse menu. They come back here for review at growing intervals.', 'آیه‌هایی را که حفظ کرده‌اید از منوی آیه علامت بزنید تا برای مرور زمان‌بندی‌شده اینجا نمایش داده شوند.', 'حدّد الآيات التي حفظتها من قائمة الآية لتظهر هنا للمراجعة على فترات متباعدة.')))
              : SliverList.builder(itemCount: memorised.length, itemBuilder: (context, i) => _verseRow(context, VerseRef.parse(memorised[i]))),
        ],
        if (_tab == 3) SliverToBoxAdapter(child: _Progress(store: s)),
        if (_tab == 0 && s.favs.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Pressable(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavedScreen())),
                radius: 16,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Icon(Icons.favorite_rounded, color: c.accent),
                    const SizedBox(width: 12),
                    Expanded(child: Text(uiText(context, '${s.favs.length} saved stories, hadith and verses', '${s.favs.length} داستان، حدیث و آیه ذخیره‌شده', '${s.favs.length} من القصص والأحاديث والآيات المحفوظة'), style: const TextStyle(fontWeight: FontWeight.w700))),
                    Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                  ]),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _verseRow(BuildContext context, VerseRef r, {String? note, IconData? trailing, VoidCallback? onTrailing, VoidCallback? onTap}) {
    final c = context.c;
    final a = Quran.I.ayah(r.s, r.a);
    final sr = Quran.I.surah(r.s);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Pressable(
        onTap: onTap ?? () => openReader(context, surah: r.s, ayah: r.a),
        radius: 16,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SurahArt(surah: r.s, size: 52, showName: false, radius: 11),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(uiText(context, '${sr.en} ${r.s}:${r.a}', 'سوره ${r.s} · آیه ${r.a}', 'سورة ${r.s} · الآية ${r.a}'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                const SizedBox(height: 4),
                Directionality(textDirection: TextDirection.rtl, child: Text(a.ar, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: kArabicFont, fontSize: 19, color: c.textSecondary))),
                if (note != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(note, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.4))),
              ]),
            ),
            if (trailing != null) IconButton(onPressed: onTrailing, icon: Icon(trailing, color: c.accent)),
          ]),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final read = store.pagesRead.length;
    final days = store.daysRead;
    final week = [for (var i = 6; i >= 0; i--) DateTime.now().subtract(Duration(days: i))];
    final maxDay = week.map((d) => days[todayKey(d)] ?? 0).fold<int>(1, (a, b) => a > b ? a : b);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(child: CircularProgressIndicator(value: read / 604, strokeWidth: 10, strokeCap: StrokeCap.round, backgroundColor: c.bg, color: c.accent)),
                Text('${(read / 604 * 100).round()}%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ]),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(uiText(context, 'Current khatam', 'ختم فعلی قرآن', 'الختمة الحالية'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 4),
                Text(uiText(context, '$read of 604 pages read', 'مطالعه $read صفحه از ۶۰۴ صفحه', 'تمت قراءة $read صفحة من أصل ٦٠٤'), style: TextStyle(color: c.textSecondary)),
                Text(uiText(context, '${store.khatams} completed', '${store.khatams} ختم کامل‌شده', '${store.khatams} ختمات مكتملة'), style: TextStyle(color: c.accent, fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(uiText(context, 'This week', 'این هفته', 'هذا الأسبوع'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
              Icon(Icons.local_fire_department_rounded, color: c.accent),
              const SizedBox(width: 4),
              Text(uiText(context, '${store.streak} day streak', '${store.streak} روز پیوستگی', 'مواظبة لمدة ${store.streak} يومًا'), style: TextStyle(color: c.accent, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 16),
            SizedBox(
              height: 110,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final d in week)
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text('${days[todayKey(d)] ?? 0}', style: TextStyle(color: c.textSecondary, fontSize: 12)),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        height: 6 + 62 * ((days[todayKey(d)] ?? 0) / maxDay),
                        decoration: BoxDecoration(color: (days[todayKey(d)] ?? 0) >= store.dailyGoalPages ? c.accent : c.accent.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(6)),
                      ),
                      const SizedBox(height: 6),
                      Text((store.languageCode == 'fa' ? const ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'] : store.languageCode == 'ar' ? const ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'] : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])[d.weekday - 1], style: TextStyle(color: c.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            Expanded(child: Text(uiText(context, 'Daily goal (pages)', 'هدف روزانه (صفحه)', 'الهدف اليومي (صفحات)'), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
            IconButton(onPressed: store.dailyGoalPages > 1 ? () => store.dailyGoalPages = store.dailyGoalPages - 1 : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
            Text('${store.dailyGoalPages}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            IconButton(onPressed: () => store.dailyGoalPages = store.dailyGoalPages + 1, icon: const Icon(Icons.add_circle_outline_rounded)),
          ]),
        ),
        const SizedBox(height: 14),
        _JuzMap(read: store.pagesRead),
        const SizedBox(height: 14),
        Pressable(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlanScreen())),
          radius: 20,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              Icon(Icons.flag_rounded, color: c.accent),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(uiText(context, 'Khatam plan', 'برنامه ختم قرآن', 'خطة ختم القرآن'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(store.plan == null ? uiText(context, 'Finish the Qur’an in a time you choose', 'قرآن را در مدت دلخواه خود ختم کنید', 'اختم القرآن خلال المدة التي تختارها') : uiText(context, 'In progress · tap to see today’s pages', 'در حال اجرا · برای دیدن صفحات امروز لمس کنید', 'قيد التنفيذ · اضغط لعرض صفحات اليوم'), style: TextStyle(color: c.textSecondary, fontSize: 13)),
              ])),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ]),
          ),
        ),
        const SizedBox(height: 22),
        Align(alignment: Alignment.centerLeft, child: Text(uiText(context, 'Milestones', 'دستاوردها', 'المراحل'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20))),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, box) {
          final badges = milestonesFor(store);
          final cols = box.maxWidth > 640 ? 4 : (box.maxWidth > 420 ? 3 : 2);
          final w = (box.maxWidth - 12 * (cols - 1)) / cols;
          return Wrap(spacing: 12, runSpacing: 12, children: [
            for (final b in badges)
              Container(
                width: w,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: b.unlocked ? c.accent.withValues(alpha: c.dark ? 0.22 : 0.12) : c.surface, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(b.icon, color: b.unlocked ? c.accent : c.textSecondary.withValues(alpha: 0.5), size: 28),
                  const SizedBox(height: 8),
                  Text(_milestoneText(b, s.languageCode, description: false), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: b.unlocked ? c.text : c.textSecondary)),
                  const SizedBox(height: 2),
                  Text(_milestoneText(b, s.languageCode, description: true), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textSecondary, fontSize: 12, height: 1.3)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: b.progress, minHeight: 5, backgroundColor: c.bg, color: c.accent),
                  ),
                  const SizedBox(height: 4),
                  Text(b.unlocked ? uiText(context, 'Done', 'انجام‌شده', 'مكتمل') : '${b.value} / ${b.target}', style: TextStyle(color: b.unlocked ? c.accent : c.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ]),
              ),
          ]);
        }),
      ]),
    );
  }
}


/// Thirty little bars: how much of each juz has been read.
class _JuzMap extends StatelessWidget {
  const _JuzMap({required this.read});
  final Set<int> read;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final starts = [for (var j = 1; j <= 30; j++) Quran.I.juzStart(j).page, 605];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(uiText(context, 'The 30 juz', '۳۰ جزء قرآن', 'الأجزاء الثلاثون'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        const SizedBox(height: 4),
        Text(uiText(context, 'Each bar fills as you read its pages.', 'با خواندن صفحات هر جزء، نوار آن تکمیل می‌شود.', 'يمتلئ كل شريط كلما قرأت صفحات الجزء.'), style: TextStyle(color: c.textSecondary, fontSize: 13)),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, box) {
          const cols = 10;
          final w = (box.maxWidth - 8 * (cols - 1)) / cols;
          return Wrap(spacing: 8, runSpacing: 10, children: [
            for (var j = 0; j < 30; j++)
              Builder(builder: (_) {
                final from = starts[j], to = starts[j + 1] - 1;
                final total = to - from + 1;
                var got = 0;
                for (var p = from; p <= to; p++) {
                  if (read.contains(p)) got++;
                }
                final f = total == 0 ? 0.0 : got / total;
                return SizedBox(
                  width: w,
                  child: Column(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: f, minHeight: 9, backgroundColor: c.bg, color: c.accent),
                    ),
                    const SizedBox(height: 4),
                    Text('${j + 1}', style: TextStyle(fontSize: 10.5, color: f >= 1 ? c.accent : c.textSecondary, fontWeight: f >= 1 ? FontWeight.w800 : FontWeight.w500)),
                  ]),
                );
              }),
          ]);
        }),
      ]),
    );
  }
}
