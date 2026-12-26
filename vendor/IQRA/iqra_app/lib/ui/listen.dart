import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n.dart';

import '../core/audio.dart';
import '../core/audio_cache.dart';
import '../core/quran.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'page_scaffold.dart';
import 'reader.dart';
import 'gradients.dart';
import 'widgets.dart';

class _Playlist {
  const _Playlist(this.title, this.ar, this.blurb, this.surahs, this.seed);
  final String title, ar, blurb;
  final List<int> surahs;
  final int seed;
}

final _playlists = <_Playlist>[
  _Playlist('Juz’ ‘Amma', 'جزء عم', 'The last part of the Qur’an, surah by surah', [78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114], 3),
  _Playlist('Before sleep', 'قبل النوم', 'Al-Mulk, As-Sajdah and the three Quls', [67, 32, 112, 113, 114], 7),
  _Playlist('Friday', 'الجمعة', 'Surah al-Kahf, recommended every Friday', [18], 1),
  _Playlist('Heart softeners', 'تلين القلوب', 'Reminders of mercy and the Hereafter', [55, 56, 67, 75, 78, 81, 82, 99, 101], 5),
  _Playlist('Stories of the prophets', 'قصص الأنبياء', 'Yusuf, Maryam, Ibrahim, Nuh, Al-Anbiya', [12, 19, 14, 71, 21], 9),
  _Playlist('Short surahs for prayer', 'قصار السور', 'Easy to memorise and recite in prayer', [112, 113, 114, 108, 110, 103, 105, 106, 107, 109, 111], 11),
  _Playlist('The Qur’an from the start', 'المصحف كاملا', 'All 114 surahs, in order', [for (var i = 1; i <= 114; i++) i], 2),
];

String _reciterLabel(String id, String language) {
  const labels = <String, (String, String)>{
    'Alafasy_128kbps': ('مشاری العفاسی', 'مشاري العفاسي'),
    'Abdul_Basit_Murattal_192kbps': ('عبدالباسط (ترتیل)', 'عبد الباسط (مرتل)'),
    'Abdul_Basit_Mujawwad_128kbps': ('عبدالباسط (تجوید)', 'عبد الباسط (مجود)'),
    'Husary_128kbps': ('محمود خلیل الحصری', 'محمود خليل الحصري'),
    'Husary_Muallim_128kbps': ('حصری (آموزشی)', 'الحصري (للتعليم)'),
    'Minshawy_Murattal_128kbps': ('محمد صدیق منشاوی (ترتیل)', 'محمد صديق المنشاوي (مرتل)'),
    'Minshawy_Mujawwad_192kbps': ('محمد صدیق منشاوی (تجوید)', 'محمد صديق المنشاوي (مجود)'),
    'Abdurrahmaan_As-Sudais_192kbps': ('عبدالرحمن السدیس', 'عبد الرحمن السديس'),
    'Saood_ash-Shuraym_128kbps': ('سعود الشریم', 'سعود الشريم'),
    'Maher_AlMuaiqly_64kbps': ('ماهر المعیقلی', 'ماهر المعيقلي'),
    'Abdullah_Basfar_192kbps': ('عبدالله بصفر', 'عبد الله بصفر'),
    'Hudhaify_128kbps': ('علی الحذیفی', 'علي الحذيفي'),
    'Muhammad_Ayyoub_128kbps': ('محمد ایوب', 'محمد أيوب'),
    'Muhammad_Jibreel_128kbps': ('محمد جبریل', 'محمد جبريل'),
    'Ghamadi_40kbps': ('سعد الغامدی', 'سعد الغامدي'),
    'Abu_Bakr_Ash-Shaatree_128kbps': ('ابوبکر شاطری', 'أبو بكر الشاطري'),
    'Hani_Rifai_192kbps': ('هانی رفاعی', 'هاني الرفاعي'),
    'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net': ('احمد العجمی', 'أحمد العجمي'),
    'Yasser_Ad-Dussary_128kbps': ('یاسر الدوسری', 'ياسر الدوسري'),
    'Nasser_Alqatami_128kbps': ('ناصر القطامی', 'ناصر القطامي'),
    'Salah_Al_Budair_128kbps': ('صلاح البدیر', 'صلاح البدير'),
  };
  final names = labels[id];
  if (names == null) return language == 'en' ? reciterName(id) : id;
  return language == 'fa' ? names.$1 : language == 'ar' ? names.$2 : reciterName(id);
}

String _playlistTitle(_Playlist p, String language) {
  if (language == 'en') return p.title;
  const fa = {
    'Juz’ ‘Amma': 'جزء عم',
    'Before sleep': 'پیش از خواب',
    'Friday': 'جمعه',
    'Heart softeners': 'نرم‌کننده‌های دل',
    'Stories of the prophets': 'داستان پیامبران',
    'Short surahs for prayer': 'سوره‌های کوتاه برای نماز',
    'The Qur’an from the start': 'قرآن از ابتدا',
  };
  const ar = {
    'Juz’ ‘Amma': 'جزء عم',
    'Before sleep': 'قبل النوم',
    'Friday': 'يوم الجمعة',
    'Heart softeners': 'رقائق القلوب',
    'Stories of the prophets': 'قصص الأنبياء',
    'Short surahs for prayer': 'سور قصيرة للصلاة',
    'The Qur’an from the start': 'القرآن من البداية',
  };
  return (language == 'fa' ? fa : ar)[p.title] ?? p.ar;
}

String _playlistBlurb(_Playlist p, String language) {
  if (language == 'en') return p.blurb;
  const fa = {
    'Juz’ ‘Amma': 'بخش پایانی قرآن، سوره به سوره',
    'Before sleep': 'ملک، سجده و سه سوره توحید',
    'Friday': 'سوره کهف؛ خواندن آن در روز جمعه توصیه شده است',
    'Heart softeners': 'یادآوری رحمت خدا و سرای آخرت',
    'Stories of the prophets': 'یوسف، مریم، ابراهیم، نوح و پیامبران',
    'Short surahs for prayer': 'سوره‌هایی کوتاه برای حفظ و قرائت در نماز',
    'The Qur’an from the start': 'تمام ۱۱۴ سوره به ترتیب',
  };
  const ar = {
    'Juz’ ‘Amma': 'الجزء الأخير من القرآن، سورةً بعد سورة',
    'Before sleep': 'الملك والسجدة والمعوذات الثلاث',
    'Friday': 'سورة الكهف، ويُستحب قراءتها يوم الجمعة',
    'Heart softeners': 'تذكير برحمة الله والآخرة',
    'Stories of the prophets': 'يوسف ومريم وإبراهيم ونوح والأنبياء',
    'Short surahs for prayer': 'سور قصيرة للحفظ والقراءة في الصلاة',
    'The Qur’an from the start': 'السور الـ١١٤ كاملة بالترتيب',
  };
  return (language == 'fa' ? fa : ar)[p.title] ?? p.ar;
}

class ListenScreen extends StatefulWidget {
  const ListenScreen({super.key});

  @override
  State<ListenScreen> createState() => _ListenScreenState();
}

class _ListenScreenState extends State<ListenScreen> {
  Map<int, int> _cached = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    await AudioCache.root();
    final reciter = context.read<AppStore>().reciter;
    final m = <int, int>{for (final s in Quran.I.surahs) s.n: AudioCache.cachedCount(reciter, s.n)};
    if (mounted) setState(() => _cached = m);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final store = context.watch<AppStore>();
    final audio = context.watch<AudioController>();
    final recent = store.recentSurahs;
    final reciter = store.reciter;
    return LargePage(
      title: uiText(context, 'Listen', 'شنیدن', 'الاستماع'),
      subtitle: _reciterLabel(reciter, store.languageCode),
      slivers: [
        if (audio.active)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: _NowCard(audio: audio),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(uiText(context, 'Persian Qur’an translation audio', 'صوت ترجمه فارسی قرآن', 'الصوت الفارسي لترجمة القرآن'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 5),
                Text(uiText(context, 'Translation by Masoud Riaei · voiced by Behrouz Razavi. Opens the publisher’s official audio library; source attribution is retained.', 'ترجمه مسعود ریاعی با صدای بهروز رضوی. کتابخانه صوتی رسمی ناشر باز می‌شود و منبع اثر مشخص است.', 'ترجمة مسعود ريائي بصوت بهروز رضوي. يفتح مكتبة الصوت الرسمية مع حفظ نسبة العمل إلى مصدره.'), style: TextStyle(color: c.textSecondary, height: 1.4, fontSize: 12.5)),
                const SizedBox(height: 10),
                Align(alignment: AlignmentDirectional.centerStart, child: FilledButton.tonalIcon(
                  onPressed: () => launchUrl(Uri.parse('https://www.masoudriaei.com/?page_id=4275'), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(uiText(context, 'Open official translation audio', 'بازکردن صوت ترجمه رسمی', 'فتح الصوت الرسمي للترجمة')),
                )),
                const SizedBox(height: 6),
                Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse('https://masoudriaei.com/wp-content/uploads/quran/quran.pdf'), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text(uiText(context, 'Open the translator’s Qur’an text (PDF)', 'مشاهده متن قرآن با ترجمه مسعود ریاعی (PDF)', 'فتح نص القرآن بترجمة مسعود ريائي (PDF)')),
                )),
              ]),
            ),
          ),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Playlists', 'فهرست‌های پخش', 'قوائم التشغيل'))),
        SliverToBoxAdapter(
          child: Shelf(height: 176, gap: 14, children: [
            for (final p in _playlists)
              Pressable(
                onTap: () => audio.playQueue(p.surahs, title: _playlistTitle(p, store.languageCode)),
                radius: 20,
                scale: 0.97,
                hover: false,
                child: ColorTile(
                  seed: p.seed,
                  width: 230,
                  height: 176,
                  radius: 20,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle),
                          child: const Icon(Icons.play_arrow_rounded, color: Colors.black87),
                        ),
                        const Spacer(),
                        Directionality(textDirection: TextDirection.rtl, child: Text(p.ar, style: const TextStyle(fontFamily: kArabicFont, color: Colors.white, fontSize: 19))),
                      ]),
                      const Spacer(),
                      Text(_playlistTitle(p, store.languageCode), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, height: 1.15)),
                      const SizedBox(height: 3),
                      Text(_playlistBlurb(p, store.languageCode), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 11.5)),
                      const SizedBox(height: 3),
                      Text(uiText(context, '${p.surahs.length} surah${p.surahs.length == 1 ? '' : 's'}', '${p.surahs.length} سوره', '${p.surahs.length} سورة'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
        if (recent.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Recently played', 'پخش‌شده‌های اخیر', 'استُمعت مؤخرًا'))),
          SliverToBoxAdapter(
            child: Shelf(height: 196, gap: 14, children: [
              for (final n in recent)
                SizedBox(
                  width: 140,
                  child: ArtTile(
                    surah: n,
                    onOpen: () => openReader(context, surah: n),
                    onPlay: () => audio.playVerse(n, 1, scope: PlayScope.surah),
                  ),
                ),
            ]),
          ),
        ],
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Reciters', 'قاریان', 'القرّاء'))),
        SliverToBoxAdapter(
          child: Shelf(height: 138, gap: 16, children: [
            for (var i = 0; i < kReciters.length; i++)
              _ReciterChip(
                index: i,
                id: kReciters[i].$1,
                name: _reciterLabel(kReciters[i].$1, store.languageCode),
                selected: kReciters[i].$1 == reciter,
                onTap: () {
                  store.reciter = kReciters[i].$1;
                  _refresh();
                  showToast(context, uiText(context, 'Reciter selected', 'قاری انتخاب شد', 'تم اختيار القارئ'));
                },
              ),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'All surahs', 'همه سوره‌ها', 'جميع السور'))),
        SliverList.builder(
          itemCount: 114,
          itemBuilder: (context, i) {
            final s = Quran.I.surah(i + 1);
            final cached = _cached[s.n] ?? 0;
            final full = cached >= s.ayahs.length;
            final playing = audio.current?.s == s.n && audio.playing;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Pressable(
                onTap: () => audio.playVerse(s.n, 1, scope: PlayScope.surah),
                radius: 14,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  child: Row(children: [
                    SurahArt(surah: s.n, size: 52, showName: false, radius: 10),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(uiText(context, s.en, s.ar, s.ar), textDirection: store.languageCode == 'en' ? TextDirection.ltr : TextDirection.rtl, style: TextStyle(fontFamily: store.languageCode == 'en' ? null : kArabicFont, fontSize: 15.5, fontWeight: FontWeight.w700, color: playing ? c.accent : c.text)),
                        Text(uiText(context, '${s.meaning} · ${s.ayahs.length} verses', '${s.ayahs.length} آیه · ${s.meccan ? 'مکی' : 'مدنی'}', '${s.ayahs.length} آية · ${s.meccan ? 'مكية' : 'مدنية'}'), style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
                      ]),
                    ),
                    if (full) Icon(Icons.download_done_rounded, size: 19, color: c.textSecondary) else if (cached > 0) Text('$cached/${s.ayahs.length}', style: TextStyle(color: c.textSecondary, fontSize: 12)),
                    const SizedBox(width: 10),
                    Icon(playing ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded, color: playing ? c.accent : c.textSecondary),
                  ]),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _NowCard extends StatelessWidget {
  const _NowCard({required this.audio});
  final AudioController audio;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final v = audio.current!;
    final s = Quran.I.surah(v.s);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        SurahArt(surah: v.s, size: 64, showName: false, radius: 14),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(audio.queueTitle != null ? uiText(context, 'PLAYLIST · ${audio.queueTitle}', 'فهرست پخش · ${audio.queueTitle}', 'قائمة التشغيل · ${audio.queueTitle}') : uiText(context, 'NOW PLAYING', 'در حال پخش', 'يُشغّل الآن'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.accent, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
            Text(uiText(context, s.en, s.ar, s.ar), textDirection: context.watch<AppStore>().languageCode == 'en' ? TextDirection.ltr : TextDirection.rtl, style: TextStyle(fontFamily: context.watch<AppStore>().languageCode == 'en' ? null : kArabicFont, fontSize: 17, fontWeight: FontWeight.w800)),
            Text(uiText(context, 'Verse ${v.a} of ${s.ayahs.length}', 'آیه ${v.a} از ${s.ayahs.length}', 'الآية ${v.a} من ${s.ayahs.length}'), style: TextStyle(color: c.textSecondary, fontSize: 13)),
          ]),
        ),
        IconButton(onPressed: audio.previousSurah, icon: const Icon(Icons.skip_previous_rounded, size: 28)),
        IconButton(onPressed: audio.toggle, icon: Icon(audio.playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, size: 40, color: c.accent)),
        IconButton(onPressed: audio.nextSurah, icon: const Icon(Icons.skip_next_rounded, size: 28)),
      ]),
    );
  }
}

class _ReciterChip extends StatelessWidget {
  const _ReciterChip({required this.index, required this.id, required this.name, required this.selected, required this.onTap});
  final int index;
  final String id, name;
  final bool selected;
  final VoidCallback onTap;

  String get _initials {
    final parts = name.replaceAll(RegExp(r'\(.*\)'), '').trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (a, b) = artColors(index * 7 + 3);
    return Pressable(
      onTap: onTap,
      radius: 70,
      scale: 0.95,
      hover: false,
      child: SizedBox(
        width: 100,
        child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: selected ? c.accent : Colors.transparent, width: 3),
              boxShadow: [BoxShadow(color: a.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: Stack(alignment: Alignment.center, children: [
              Positioned.fill(child: CustomPaint(painter: GradientPainter.linear([a, b], radius: 40))),
              selected ? const Icon(Icons.check_rounded, color: Colors.white, size: 36) : Text(_initials, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(height: 8),
          Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? c.accent : c.text, height: 1.2)),
        ]),
      ),
    );
  }
}
