import 'package:flutter/material.dart';
import 'l10n.dart';
import 'package:provider/provider.dart';

import '../core/audio_cache.dart';
import '../core/downloads.dart';
import '../core/quran.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'page_scaffold.dart';
import 'widgets.dart';

String _localizedReciter(AppStore store) {
  const fa = {
    'Alafasy_128kbps':'مشاری عفاسی','Abdul_Basit_Murattal_192kbps':'عبدالباسط (ترتیل)','Abdul_Basit_Mujawwad_128kbps':'عبدالباسط (تجوید)',
    'Husary_128kbps':'محمود خلیل حصری','Husary_Muallim_128kbps':'حصری (آموزشی)','Minshawy_Murattal_128kbps':'محمد صدیق منشاوی (ترتیل)',
    'Minshawy_Mujawwad_192kbps':'محمد صدیق منشاوی (تجوید)','Abdurrahmaan_As-Sudais_192kbps':'عبدالرحمن سدیس','Saood_ash-Shuraym_128kbps':'سعود شریم',
    'Maher_AlMuaiqly_64kbps':'ماهر معیقلی','Abdullah_Basfar_192kbps':'عبدالله بصفر','Hudhaify_128kbps':'علی حذیفی',
    'Muhammad_Ayyoub_128kbps':'محمد ایوب','Muhammad_Jibreel_128kbps':'محمد جبریل','Ghamadi_40kbps':'سعد غامدی',
    'Abu_Bakr_Ash-Shaatree_128kbps':'ابوبکر شاطری','Hani_Rifai_192kbps':'هانی رفاعی','Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net':'احمد عجمی',
    'Yasser_Ad-Dussary_128kbps':'یاسر دوسری','Nasser_Alqatami_128kbps':'ناصر قطامی','Salah_Al_Budair_128kbps':'صلاح بدیر'
  };
  const ar = {
    'Alafasy_128kbps':'مشاري العفاسي','Abdul_Basit_Murattal_192kbps':'عبد الباسط (مرتل)','Abdul_Basit_Mujawwad_128kbps':'عبد الباسط (مجود)',
    'Husary_128kbps':'محمود خليل الحصري','Husary_Muallim_128kbps':'الحصري (للتعليم)','Minshawy_Murattal_128kbps':'محمد صديق المنشاوي (مرتل)',
    'Minshawy_Mujawwad_192kbps':'محمد صديق المنشاوي (مجود)','Abdurrahmaan_As-Sudais_192kbps':'عبد الرحمن السديس','Saood_ash-Shuraym_128kbps':'سعود الشريم',
    'Maher_AlMuaiqly_64kbps':'ماهر المعيقلي','Abdullah_Basfar_192kbps':'عبد الله بصفر','Hudhaify_128kbps':'علي الحذيفي',
    'Muhammad_Ayyoub_128kbps':'محمد أيوب','Muhammad_Jibreel_128kbps':'محمد جبريل','Ghamadi_40kbps':'سعد الغامدي',
    'Abu_Bakr_Ash-Shaatree_128kbps':'أبو بكر الشاطري','Hani_Rifai_192kbps':'هاني الرفاعي','Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net':'أحمد العجمي',
    'Yasser_Ad-Dussary_128kbps':'ياسر الدوسري','Nasser_Alqatami_128kbps':'ناصر القطامي','Salah_Al_Budair_128kbps':'صلاح البدير'
  };
  if (store.languageCode == 'fa') return fa[store.reciter] ?? 'قاری انتخاب‌شده';
  if (store.languageCode == 'ar') return ar[store.reciter] ?? 'القارئ المحدد';
  return reciterName(store.reciter);
}

String _mb(int bytes) => bytes > 1e9 ? '${(bytes / 1e9).toStringAsFixed(2)} GB' : '${(bytes / 1e6).toStringAsFixed(1)} MB';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  int _bytes = 0;
  bool _checkingAudioSize = false;
  Map<int, int> _cached = {};
  final Map<int, Future<int?>> _sizeChecks = {};
  String? _sizeReciter;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _downloadAudio(List<int> surahs, String reciter) async {
    if (_checkingAudioSize || context.read<DownloadManager>().busy) return;
    setState(() => _checkingAudioSize = true);
    final bytes = await AudioCache.downloadBytesForSurahs(reciter, surahs);
    if (!mounted) return;
    setState(() => _checkingAudioSize = false);

    final language = context.read<AppStore>().languageCode;
    final sizeText = bytes == null
        ? uiTextFor(language,
            'The audio host did not provide a reliable total size. The download size cannot be confirmed before starting.',
            'سرور صوتی حجم دقیق همه فایل‌ها را اعلام نکرد؛ بنابراین حجم کل پیش از شروع قابل تأیید نیست.',
            'لم يوفّر خادم الصوت حجمًا موثوقًا لكل الملفات؛ لذلك لا يمكن تأكيد الحجم الإجمالي قبل البدء.')
        : uiTextFor(language,
            'Exact download size: ${_mb(bytes)} (${bytes.toString()} bytes)',
            'حجم دقیق دانلود: ${_mb(bytes)} (${bytes.toString()} بایت)',
            'حجم التنزيل الدقيق: ${_mb(bytes)} (${bytes.toString()} بايت)');

    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(uiTextFor(language, 'Confirm audio download', 'تأیید دریافت صوت', 'تأكيد تنزيل الصوت')),
        content: Text('$sizeText\n\n${uiTextFor(language, 'Already downloaded files will be skipped.', 'فایل‌هایی که قبلاً دریافت شده‌اند دوباره دانلود نمی‌شوند.', 'سيتم تخطي الملفات التي تم تنزيلها مسبقًا.')}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(uiTextFor(language, 'Cancel', 'لغو', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(uiTextFor(language, 'Download', 'دریافت', 'تنزيل')),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    await context.read<DownloadManager>().downloadSurahs(surahs, reciter);
    if (mounted) {
      for (final surah in surahs) {
        _sizeChecks.remove(surah);
      }
      _refresh();
    }
  }

  Future<void> _refresh() async {
    await AudioCache.root();
    final reciter = context.read<AppStore>().reciter;
    final m = <int, int>{for (final s in Quran.I.surahs) s.n: AudioCache.cachedCount(reciter, s.n)};
    final b = await AudioCache.totalBytes();
    if (mounted) {
      setState(() {
        _cached = m;
        _bytes = b;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final store = context.watch<AppStore>();
    final dl = context.watch<DownloadManager>();
    final reciter = store.reciter;
    if (_sizeReciter != reciter) {
      _sizeReciter = reciter;
      _sizeChecks.clear();
    }
    final tafsir = Quran.I.tafsirs.firstWhere((t) => t.id == store.tafsirId, orElse: () => Quran.I.tafsirs.first);

    Widget card(List<Widget> children) => Container(
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
          child: Material(type: MaterialType.transparency, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
        );

    final fullSurahs = [for (final s in Quran.I.surahs) if ((_cached[s.n] ?? 0) >= s.ayahs.length) s.n];

    return LargePage(
      title: uiText(context, 'Downloads', 'دریافت‌ها', 'التنزيلات'),
      subtitle: uiText(context, '${_mb(_bytes)} on this device', '${_mb(_bytes)} در این دستگاه', '${_mb(_bytes)} على هذا الجهاز'),
      maxWidth: 760,
      slivers: [
        SliverToBoxAdapter(
          child: card([
            Text(uiText(context, 'Recitation · ${reciterName(reciter)}', 'تلاوت · ${_localizedReciter(store)}', 'التلاوة · ${_localizedReciter(store)}'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 4),
            Text(uiText(context, '${fullSurahs.length} of 114 surahs are fully available offline for this reciter. Change the reciter in Listen.', '${fullSurahs.length} سوره از ۱۱۴ سوره برای این قاری به‌طور کامل آفلاین در دسترس است. قاری را در بخش شنیدن تغییر دهید.', '${fullSurahs.length} سورة من أصل ١١٤ متاحة بالكامل دون اتصال لهذا القارئ. غيّر القارئ من قسم الاستماع.'), style: TextStyle(color: c.textSecondary, height: 1.4)),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton.tonalIcon(
                onPressed: dl.busy ? null : () async {
                  await _downloadAudio([for (var i = 78; i <= 114; i++) i], reciter);
                  _refresh();
                },
                icon: const Icon(Icons.download_rounded),
                label: Text(uiText(context, 'Juz’ ‘Amma', 'جزء عمّ', 'جزء عمّ')),
              ),
              FilledButton.tonalIcon(
                onPressed: dl.busy ? null : () async {
                  await _downloadAudio([for (var i = 1; i <= 114; i++) i], reciter);
                  _refresh();
                },
                icon: const Icon(Icons.cloud_download_rounded),
                label: Text(uiText(context, 'Whole Qur’an (large)', 'کل قرآن (حجم زیاد)', 'القرآن كاملًا (حجم كبير)')),
              ),
              if (dl.busy) OutlinedButton.icon(onPressed: dl.cancel, icon: const Icon(Icons.stop_rounded), label: Text(uiText(context, 'Stop', 'توقف', 'إيقاف'))),
              OutlinedButton.icon(
                onPressed: dl.busy ? null : () async {
                  await AudioCache.clear();
                  _refresh();
                  if (mounted) showToast(context, uiTextFor(context.read<AppStore>().languageCode, 'Downloaded recitations removed', 'تلاوت‌های دانلودشده حذف شدند', 'تم حذف التلاوات التي تم تنزيلها'));
                },
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(uiText(context, 'Remove all', 'حذف همه', 'إزالة الكل')),
              ),
            ]),
            if (_checkingAudioSize)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(color: c.accent, backgroundColor: c.bg, minHeight: 5, borderRadius: BorderRadius.circular(4)),
                    const SizedBox(height: 7),
                    Text(
                      uiText(context, 'Checking remote audio file sizes…', 'در حال بررسی حجم فایل‌های صوتی از سرور…', 'جارٍ التحقق من أحجام الملفات الصوتية من الخادم…'),
                      style: TextStyle(color: c.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            if (dl.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  uiText(context, 'Download failed. Check your connection and try again.', 'دریافت ناموفق بود. اتصال اینترنت را بررسی کنید و دوباره تلاش کنید.', 'فشل التنزيل. تحقق من اتصالك بالإنترنت ثم حاول مجدداً.'),
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
          ]),
        ),
        SliverToBoxAdapter(
          child: card([
            Text(uiText(context, 'Tafsir · ${tafsir.name}', 'تفسیر · ${tafsir.name}', 'التفسير · ${tafsir.name}'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 4),
            Text(uiText(context, 'Tafsir downloads one surah at a time as you read. Download the whole book to use it offline.', 'تفسیر هنگام مطالعه، هر بار یک سوره را دریافت می‌کند. برای استفاده آفلاین، کل کتاب را دریافت کنید.', 'يُنزل التفسير سورةً تلو الأخرى أثناء القراءة. نزّل الكتاب كاملًا لاستخدامه دون اتصال.'), style: TextStyle(color: c.textSecondary, height: 1.4)),
            const SizedBox(height: 12),
            if (dl.tafsirProgress != null) ...[
              LinearProgressIndicator(value: dl.tafsirProgress, color: c.accent, backgroundColor: c.bg, minHeight: 6, borderRadius: BorderRadius.circular(4)),
              const SizedBox(height: 6),
              Text('${(dl.tafsirProgress! * 100).round()}%', style: TextStyle(color: c.textSecondary)),
            ] else
              FilledButton.tonalIcon(
                onPressed: dl.busy ? null : () => dl.downloadTafsir(tafsir.id, tafsir.name),
                icon: const Icon(Icons.download_rounded),
                label: Text(uiText(context, 'Download this tafsir', 'دریافت این تفسیر', 'تنزيل هذا التفسير')),
              ),
          ]),
        ),
        SliverToBoxAdapter(child: SectionHeader(uiText(context, 'Surahs', 'سوره‌ها', 'السور'))),
        SliverList.builder(
          itemCount: 114,
          itemBuilder: (context, i) {
            final s = Quran.I.surah(i + 1);
            final have = _cached[s.n] ?? 0;
            final full = have >= s.ayahs.length;
            final prog = dl.audioProgress[s.n];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
              child: Row(children: [
                SizedBox(width: 34, child: Text('${s.n}', style: TextStyle(color: c.textSecondary, fontWeight: FontWeight.w700))),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  store.languageCode == 'en'
                      ? Text(s.en, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5))
                      : Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(s.ar, textAlign: TextAlign.start, style: const TextStyle(fontFamily: kArabicFont, fontWeight: FontWeight.w600, fontSize: 14.5)),
                        ),
                  FutureBuilder<int?>(
                    future: _sizeChecks.putIfAbsent(s.n, () => AudioCache.downloadBytesForSurahs(reciter, [s.n])),
                    builder: (context, snapshot) {
                      final label = snapshot.connectionState != ConnectionState.done
                          ? uiText(context, 'Checking exact size…', 'در حال بررسی حجم دقیق…', 'جارٍ التحقق من الحجم الدقيق…')
                          : snapshot.data == null
                              ? uiText(context, 'Exact size unavailable', 'حجم دقیق در دسترس نیست', 'الحجم الدقيق غير متاح')
                              : uiText(context, 'Download size: ${_mb(snapshot.data!)} (${snapshot.data} bytes)', 'حجم دانلود: ${_mb(snapshot.data!)} (${snapshot.data} بایت)', 'حجم التنزيل: ${_mb(snapshot.data!)} (${snapshot.data} بايت)');
                      return Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textSecondary, fontSize: 11.5));
                    },
                  ),
                ])),
                if (prog != null)
                  SizedBox(width: 90, child: LinearProgressIndicator(value: prog, color: c.accent, backgroundColor: c.surface, minHeight: 5, borderRadius: BorderRadius.circular(3)))
                else if (full)
                  Icon(Icons.download_done_rounded, color: c.accent, size: 22)
                else ...[
                  if (have > 0) Text('$have/${s.ayahs.length}', style: TextStyle(color: c.textSecondary, fontSize: 12)),
                  IconButton(
                    onPressed: dl.busy ? null : () async {
                      await _downloadAudio([s.n], reciter);
                      _refresh();
                    },
                    icon: Icon(Icons.download_rounded, color: c.textSecondary, size: 22),
                  ),
                ],
              ]),
            );
          },
        ),
      ],
    );
  }
}
