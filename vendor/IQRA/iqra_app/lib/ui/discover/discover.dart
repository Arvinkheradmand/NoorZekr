import 'package:flutter/material.dart';
import '../l10n.dart';
import 'package:provider/provider.dart';

import '../../core/content.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../page_scaffold.dart';
import '../shell.dart';
import '../widgets.dart';
import 'discover_widgets.dart';
import 'lists.dart';

String _collectionTitle(Map<String, dynamic> collection, String language) {
  if (language == 'en') return collection['title'] as String;
  const fa = {
    'quran-duas':'دعاهای قرآن','protection':'حفاظت و پناه‌جویی','friday':'جمعه','ramadan':'رمضان و شب قدر','eid':'عید','hajj':'حج و خانه خدا','patience':'صبر و دشواری','gratitude':'سپاسگزاری و ستایش','forgiveness':'آمرزش و رحمت','knowledge':'دانش و هدایت','family':'پدر و مادر و خانواده','trust':'توکل بر خدا','night':'نماز شب','mercy':'رحمت خدا','reflection':'اندیشه در آفرینش','character':'اخلاق و رفتار','justice':'عدالت','brotherhood':'برادری و همبستگی','spending':'بخشش در راه خدا','ease':'امید و گشایش','akhirah':'دنیا و آخرت'
  };
  const ar = {
    'quran-duas':'أدعية القرآن','protection':'التحصين والاستعاذة','friday':'يوم الجمعة','ramadan':'رمضان وليلة القدر','eid':'العيد','hajj':'الحج والبيت الحرام','patience':'الصبر والابتلاء','gratitude':'الشكر والحمد','forgiveness':'المغفرة والرحمة','knowledge':'العلم والهداية','family':'الوالدان والأسرة','trust':'التوكل على الله','night':'قيام الليل','mercy':'رحمة الله','reflection':'التفكر في الخلق','character':'مكارم الأخلاق','justice':'العدل','brotherhood':'الأخوة والوحدة','spending':'الإنفاق في سبيل الله','ease':'الأمل والفرج','akhirah':'الدنيا والآخرة'
  };
  final id = collection['id'] as String;
  return (language == 'fa' ? fa : ar)[id] ?? collection['ar'] as String? ?? collection['title'] as String;
}

String _shelfTitle(Map<String, dynamic> shelf, String language) {
  if (language == 'en') return shelf['title'] as String;
  const fa = {'prophets':'داستان پیامبران','quran':'داستان‌های قرآن','sira':'زندگی پیامبر','companions':'یاران پیامبر','situations':'موقعیت‌های نبوی','told':'داستان‌های روایت‌شده از پیامبر','women':'زنان مؤمن','scholars':'عالمان و دانش‌پژوهان','history':'رویدادهای تاریخ اسلام'};
  const ar = {'prophets':'قصص الأنبياء','quran':'قصص القرآن','sira':'السيرة النبوية','companions':'الصحابة','situations':'مواقف نبوية','told':'قصص رواها النبي ﷺ','women':'نساء مؤمنات','scholars':'العلماء وطلاب العلم','history':'محطات من التاريخ الإسلامي'};
  final id = shelf['id'] as String;
  return (language == 'fa' ? fa : ar)[id] ?? shelf['ar'] as String? ?? shelf['title'] as String;
}

int _seed(String s) => s.codeUnits.fold<int>(11, (a, b) => (a * 31 + b) & 0xFFFF);

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final content = Content.I;
    final store = context.watch<AppStore>();
    final shelves = content.shelves;
    final saved = store.favs;
    return LargePage(
      title: uiText(context, 'Discover', 'کشف و آشنایی', 'اكتشف'),
      subtitle: uiText(context, '${content.stories.length} stories · ${content.hadith.length} hadith · guides, duas and more', '${content.stories.length} داستان · ${content.hadith.length} حدیث · راهنماها و دعاها', '${content.stories.length} قصة · ${content.hadith.length} حديث · أدلة وأدعية والمزيد'),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Pressable(
              onTap: () => AppShell.of(context)?.go(Section.search),
              radius: 14,
              hover: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Icon(Icons.search_rounded, color: c.textSecondary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(uiText(context, 'Stories, hadith, duas, names…', 'داستان‌ها، حدیث‌ها، دعاها و نام‌ها…', 'قصص وأحاديث وأدعية وأسماء…'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textSecondary, fontSize: 15))),
                ]),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Daily remembrance', 'ذکرهای روزانه', 'الأذكار اليومية'))),
        SliverToBoxAdapter(
          child: Shelf(height: 112, gap: 12, children: [
            _Tile(uiText(context, 'Morning adhkar', 'اذکار صبح', 'أذكار الصباح'), 'أذكار الصباح', Icons.wb_twilight_rounded, 1, () => _push(context, const AdhkarScreen(kind: 'morning'))),
            _Tile(uiText(context, 'Evening adhkar', 'اذکار شامگاه', 'أذكار المساء'), 'أذكار المساء', Icons.nights_stay_rounded, 3, () => _push(context, const AdhkarScreen(kind: 'evening'))),
            _Tile(uiText(context, 'After the prayer', 'پس از نماز', 'بعد الصلاة'), 'بعد الصلاة', Icons.mosque_rounded, 5, () => _push(context, HisnChapterByTitle(title: 'after completing the prayer', heading: store.languageCode == 'fa' ? 'پس از نماز' : store.languageCode == 'ar' ? 'بعد الصلاة' : 'After the prayer'))),
            _Tile(uiText(context, 'Before sleep', 'پیش از خواب', 'أذكار النوم'), 'أذكار النوم', Icons.bedtime_rounded, 7, () => _push(context, HisnChapterByTitle(title: 'before sleeping', heading: store.languageCode == 'fa' ? 'پیش از خواب' : store.languageCode == 'ar' ? 'قبل النوم' : 'Before you sleep'))),
            _Tile(uiText(context, 'All duas', 'همه دعاها', 'حصن المسلم'), 'حصن المسلم', Icons.favorite_rounded, 9, () => _push(context, const HisnScreen())),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Stories and history', 'داستان‌ها و تاریخ', 'القصص والتاريخ'))),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LayoutBuilder(builder: (context, box) {
              final cols = box.maxWidth > 760 ? 3 : (box.maxWidth > 480 ? 2 : 1);
              final w = (box.maxWidth - 14 * (cols - 1)) / cols;
              return Wrap(spacing: 14, runSpacing: 14, children: [
                for (var i = 0; i < shelves.length; i++)
                  SizedBox(
                    width: w,
                    child: Reveal(
                      index: i,
                      child: Pressable(
                        onTap: () => _push(context, ShelfScreen(id: shelves[i]['id'] as String)),
                        radius: 20,
                        scale: 0.97,
                        hover: false,
                        child: ColorTile(
                          seed: _seed(shelves[i]['id'] as String),
                          height: 118,
                          radius: 20,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                                  Text(uiText(context, '${content.storiesOf(shelves[i]['id'] as String).length} stories', '${content.storiesOf(shelves[i]['id'] as String).length} داستان', '${content.storiesOf(shelves[i]['id'] as String).length} قصة'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 3),
                                  Text(_shelfTitle(shelves[i], store.languageCode), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800, height: 1.15)),
                                ]),
                              ),
                              Directionality(textDirection: TextDirection.rtl, child: Text(shelves[i]['ar'] as String, style: TextStyle(fontFamily: kArabicFont, color: Colors.white.withValues(alpha: 0.9), fontSize: 19))),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]);
            }),
          ),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'The life of the Prophet ﷺ', 'زندگی پیامبر ﷺ', 'سيرة النبي ﷺ'))),
        SliverToBoxAdapter(
          child: Shelf(height: 214, children: [
            for (final st in content.storiesOf('sira').take(12)) StoryTile(story: st, width: 168),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Hadith', 'حدیث', 'الحديث'), onMore: () => _push(context, const HadithScreen()))),
        SliverToBoxAdapter(
          child: Shelf(height: 46, gap: 8, children: [
            for (final t in kHadithThemes) Pill(hadithThemeLabel(context, t.$1), onTap: () => _push(context, HadithScreen(theme: t.$1))),
            Pill(uiText(context, 'The Forty Hadith', 'چهل حدیث نووی', 'الأربعون النووية'), onTap: () => _push(context, const NawawiScreen()), icon: Icons.menu_book_rounded),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Collections', 'مجموعه‌ها', 'المجموعات'), onMore: () => _push(context, const CollectionsScreen()))),
        SliverToBoxAdapter(
          child: Shelf(height: 138, gap: 12, children: [
            for (final col in content.collections.take(12))
              Pressable(
                onTap: () => _push(context, CollectionScreen(id: col['id'] as String)),
                radius: 20,
                scale: 0.97,
                hover: false,
                child: ColorTile(
                  seed: _seed(col['id'] as String),
                  width: 190,
                  height: 138,
                  radius: 20,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Directionality(textDirection: TextDirection.rtl, child: Align(alignment: Alignment.centerRight, child: Text(col['ar'] as String, style: const TextStyle(fontFamily: kArabicFont, color: Colors.white, fontSize: 20)))),
                      const Spacer(),
                      Text(_collectionTitle(col, store.languageCode), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800, height: 1.2)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Learn', 'یادگیری', 'تعلّم'))),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              _Row(Icons.checklist_rounded, uiText(context, 'Step-by-step guides', 'راهنماهای گام‌به‌گام', 'أدلة خطوة بخطوة'), uiText(context, 'Wudu, the prayer, Friday, fasting, Eid, Umrah, Hajj', 'وضو، نماز، جمعه، روزه، عید، عمره و حج', 'الوضوء والصلاة والجمعة والصيام والعيد والعمرة والحج'), () => _push(context, const GuidesScreen())),
              _Row(Icons.auto_awesome_rounded, uiText(context, 'The 99 Names of Allah', '۹۹ نام نیکوی خداوند', 'أسماء الله الحسنى التسعة والتسعون'), uiText(context, 'With meanings', 'همراه با معنا', 'مع المعاني'), () => _push(context, const NamesScreen())),
              _Row(Icons.menu_book_rounded, uiText(context, 'The Forty Hadith of an-Nawawi', 'چهل حدیث نووی', 'الأربعون النووية'), uiText(context, 'Arabic with a short summary', 'متن عربی همراه با خلاصه کوتاه', 'باللغة العربية مع ملخص موجز'), () => _push(context, const NawawiScreen())),
              _Row(Icons.format_list_numbered_rounded, uiText(context, 'About each surah', 'درباره هر سوره', 'عن كل سورة'), uiText(context, 'A short introduction to all 114', 'معرفی کوتاهی از هر ۱۱۴ سوره', 'نبذة موجزة عن السور الـ 114'), () => _push(context, const SurahGuideScreen())),
              _Row(Icons.event_rounded, uiText(context, 'Fasting through the year', 'روزه‌های مستحب در طول سال', 'الصيام المستحب على مدار العام'), uiText(context, 'Recommended days and their basis', 'روزهای پیشنهادی و مستندات آن‌ها', 'الأيام المستحبة وأدلتها'), () => _push(context, const FastingScreen())),
              _Row(Icons.sentiment_satisfied_alt_rounded, uiText(context, 'Duas for moments', 'دعاهای موقعیت‌های گوناگون', 'أدعية لمختلف المواقف'), uiText(context, 'Waking, travelling, hardship, joy', 'بیداری، سفر، سختی و شادی', 'الاستيقاظ والسفر والشدة والفرح'), () => _push(context, const MomentsScreen())),
            ]),
          ),
        ),
        if (saved.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Saved', 'ذخیره‌شده‌ها', 'المحفوظات'), onMore: () => _push(context, const SavedScreen()))),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(uiText(context, '${saved.length} saved item${saved.length == 1 ? '' : 's'} · tap to open', '${saved.length} مورد ذخیره‌شده · برای بازکردن لمس کنید', '${saved.length} عنصر محفوظ · اضغط للفتح'), style: TextStyle(color: c.textSecondary)),
            ),
          ),
        ],
      ],
    );
  }

  static void _push(BuildContext context, Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
}

class _Tile extends StatelessWidget {
  const _Tile(this.title, this.ar, this.icon, this.seed, this.onTap);
  final String title, ar;
  final IconData icon;
  final int seed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      radius: 20,
      scale: 0.96,
      hover: false,
      child: ColorTile(
        seed: seed,
        width: 172,
        height: 112,
        radius: 20,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: Colors.white, size: 26),
              const Spacer(),
              Text(ar, style: const TextStyle(fontFamily: kArabicFont, color: Colors.white, fontSize: 16)),
            ]),
            const Spacer(),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
          ]),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.title, this.sub, this.onTap);
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      radius: 14,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: c.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(sub, style: TextStyle(color: c.textSecondary, fontSize: 13)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: c.textSecondary),
        ]),
      ),
    );
  }
}
