import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:provider/provider.dart';

import '../../core/content.dart';
import '../../core/hijri_events.dart';
import '../../core/prayer.dart';
import '../../core/quran.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../page_scaffold.dart';
import '../l10n.dart';
import '../discover/story_screen.dart';
import '../widgets.dart';
import 'prayer_screen.dart';
import 'qibla_screen.dart';

void _open(BuildContext context, Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

String _toolText(BuildContext context, String en, String fa, String ar) {
  final language = context.read<AppStore>().languageCode;
  return language == 'fa' ? fa : language == 'ar' ? ar : en;
}

double tasbihCounterDiameter(double viewportWidth, {double availableHeight = 720}) =>
    math.min(420.0, math.max(0.0, math.min(viewportWidth - 48, availableHeight * 0.52)));

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, IconData, Widget Function())>[
      (_toolText(context, 'Prayer times', 'اوقات نماز', 'أوقات الصلاة'), _toolText(context, 'Times and qibla for your city', 'اوقات نماز و قبله شهر شما', 'مواقيت الصلاة والقبلة لمدينتك'), Icons.access_time_filled_rounded, () => const PrayerScreen()),
      (_toolText(context, 'Qibla', 'قبله‌نما', 'القبلة'), _toolText(context, 'A live compass to the Ka‘bah', 'قطب‌نمای زنده به سوی کعبه', 'بوصلة مباشرة نحو الكعبة'), Icons.explore_rounded, () => const QiblaScreen()),
      (_toolText(context, 'Tasbih', 'ذکرشمار', 'المسبحة'), _toolText(context, 'A counter with haptics', 'شمارش ذکر همراه با بازخورد لمسی', 'عداد للأذكار مع اهتزاز'), Icons.repeat_rounded, () => const TasbihScreen()),
      (_toolText(context, 'Hijri calendar', 'تقویم هجری', 'التقويم الهجري'), _toolText(context, 'Occasions and a date converter', 'مناسبت‌ها و تبدیل تاریخ', 'المناسبات وتحويل التاريخ'), Icons.calendar_month_rounded, () => const CalendarScreen()),
      (_toolText(context, 'Salah tracker', 'پیگیری نمازها', 'متابعة الصلاة'), _toolText(context, 'Mark your prayers, keep a streak', 'نمازها را ثبت و پیوستگی را دنبال کنید', 'سجّل صلواتك وتابع المواظبة'), Icons.check_circle_rounded, () => const SalahScreen()),
      (_toolText(context, 'Quiz', 'آزمون', 'اختبار'), _toolText(context, 'Names, surahs, stories and basics', 'نام‌ها، سوره‌ها، داستان‌ها و مبانی', 'الأسماء والسور والقصص والأساسيات'), Icons.quiz_rounded, () => const QuizScreen()),
      (_toolText(context, 'Zakat calculator', 'محاسبه زکات', 'حاسبة الزكاة'), _toolText(context, 'Work out zakat on your wealth', 'محاسبه زکات دارایی', 'احسب زكاة أموالك'), Icons.volunteer_activism_rounded, () => const ZakatScreen()),
    ];
    return LargePage(
      title: _toolText(context, 'Tools', 'ابزارها', 'الأدوات'),
      subtitle: _toolText(context, 'Everyday helpers, all on your device', 'ابزارهای کاربردی، همگی روی دستگاه شما', 'أدوات يومية مفيدة على جهازك'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 330, mainAxisSpacing: 14, crossAxisSpacing: 14, mainAxisExtent: 156),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final it = items[i];
              return Reveal(
                index: i,
                child: Pressable(
                  onTap: () => _open(context, it.$4()),
                  radius: 22,
                  scale: 0.97,
                  hover: false,
                  child: ColorTile(
                    seed: i * 2 + 1,
                    radius: 22,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(it.$3, color: Colors.white, size: 32),
                        const Spacer(),
                        Text(it.$1, maxLines: 1, overflow: TextOverflow.ellipsis, softWrap: false, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                        Text(it.$2, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 13, height: 1.2)),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Tasbih and dhikr library
class _Dhikr {
  const _Dhikr(this.id, this.arabic, this.fa, this.en, this.meaningFa, this.meaningEn,
      {this.meaningAr = '', this.ar = '', this.sequence = const []});
  final String id, arabic, fa, en, meaningFa, meaningEn, meaningAr, ar;
  final List<(String, int)> sequence;

  static const defaults = <_Dhikr>[
    _Dhikr('salawat', 'اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ وَآلِ مُحَمَّدٍ', 'صلوات', 'Salawat', 'خدایا بر محمد و خاندان محمد درود فرست', 'O Allah, bless Muhammad and the family of Muhammad'),
    _Dhikr('istighfar', 'أَسْتَغْفِرُ اللَّهَ رَبِّي وَأَتُوبُ إِلَيْهِ', 'استغفار', 'Istighfar', 'از خداوند آمرزش می‌خواهم و به سوی او بازمی‌گردم', 'I seek forgiveness from Allah and repent to Him'),
    _Dhikr('subhanallah', 'سُبْحَانَ اللَّهِ', 'سبحان‌الله', 'SubhanAllah', 'خداوند پاک و منزّه است', 'Glory be to Allah'),
    _Dhikr('alhamdulillah', 'الْحَمْدُ لِلَّهِ', 'الحمدلله', 'Alhamdulillah', 'همه ستایش‌ها مخصوص خداوند است', 'All praise is for Allah'),
    _Dhikr('allahuakbar', 'اللَّهُ أَكْبَرُ', 'الله‌اکبر', 'Allahu Akbar', 'خداوند بزرگ‌تر است', 'Allah is the Greatest'),
    _Dhikr('hasbunallah', 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ', 'حسبنا الله', 'HasbunAllah', 'خدا ما را کافی است و او بهترین کارساز است', 'Allah is sufficient for us'),
    _Dhikr('la_ilaha', 'لَا إِلَٰهَ إِلَّا اللَّهُ', 'لا اله الا الله', 'La ilaha illa Allah', 'معبودی جز خداوند نیست', 'There is no deity except Allah'),
    _Dhikr('ayat_kursi', 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ', 'آیت‌الکرسی', 'Ayat al-Kursi', 'خداوندی جز او نیست؛ زنده و برپادارنده است', 'Allah, there is no deity except Him'),
    _Dhikr('tasbih_fatima', 'اللَّهُ أَكْبَرُ • الْحَمْدُ لِلَّهِ • سُبْحَانَ اللَّهِ', 'تسبیحات حضرت زهرا (س)', 'Tasbih of Fatimah', '۳۴ الله‌اکبر، ۳۳ الحمدلله و ۳۳ سبحان‌الله', '34 Allahu Akbar, 33 Alhamdulillah, 33 SubhanAllah', sequence: [('اللَّهُ أَكْبَرُ', 34), ('الْحَمْدُ لِلَّهِ', 33), ('سُبْحَانَ اللَّهِ', 33)]),
    _Dhikr('tasbihat_ali', 'سُبْحَانَ اللَّهِ • الْحَمْدُ لِلَّهِ • اللَّهُ أَكْبَرُ • لَا إِلَٰهَ إِلَّا اللَّهُ', 'تسبیحات امیرالمؤمنین (ع)', 'Tasbihat of Imam Ali', 'پس از هر نماز واجب: ۱۰ سبحان‌الله، ۱۰ الحمدلله، ۱۰ الله‌اکبر و ۱۰ لا اله الا الله؛ در مجموع ۴۰ ذکر.', 'After each obligatory prayer: 10 SubhanAllah, 10 Alhamdulillah, 10 Allahu Akbar and 10 La ilaha illa Allah; 40 total.', sequence: [('سُبْحَانَ اللَّهِ', 10), ('الْحَمْدُ لِلَّهِ', 10), ('اللَّهُ أَكْبَرُ', 10), ('لَا إِلَٰهَ إِلَّا اللَّهُ', 10)]),
  ];
}

String _arabicDhikrName(String id, String fallback) => const {
  'salawat': 'الصلاة على النبي',
  'istighfar': 'الاستغفار',
  'subhanallah': 'سبحان الله',
  'alhamdulillah': 'الحمد لله',
  'allahuakbar': 'الله أكبر',
  'hasbunallah': 'حسبنا الله',
  'la_ilaha': 'لا إله إلا الله',
  'ayat_kursi': 'آية الكرسي',
  'tasbih_fatima': 'تسبيح الزهراء',
  'tasbihat_ali': 'تسبيحات أمير المؤمنين',
}[id] ?? fallback;

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 150));
  late String _selected = context.read<AppStore>().uiStr('dhikrSelected') ?? 'subhanallah';

  String _t(String en, String fa, String ar) {
    final language = context.read<AppStore>().languageCode;
    return language == 'fa' ? fa : language == 'ar' ? ar : en;
  }

  List<Map<String, dynamic>> get _custom => context.read<AppStore>().customDhikr;
  List<_Dhikr> _items() => [
    ..._Dhikr.defaults,
    for (final item in _custom)
      _Dhikr(item['id'] as String, item['arabic'] as String, item['fa'] as String,
        item['en'] as String, item['meaningFa'] as String? ?? '',
        item['meaningEn'] as String? ?? '', meaningAr: item['meaningAr'] as String? ?? '', ar: item['ar'] as String? ?? ''),
  ];

  void _select(AppStore store, _Dhikr dhikr) {
    setState(() => _selected = dhikr.id);
    store.setUiStr('dhikrSelected', dhikr.id);
    store.tasbihCount = 0;
    store.dhikrStage = 0;
  }

  void _increment(AppStore store, _Dhikr dhikr) {
    HapticFeedback.selectionClick();
    if (dhikr.sequence.isEmpty) {
      store.tasbihTap();
    } else {
      final stage = store.dhikrStage.clamp(0, dhikr.sequence.length - 1);
      final target = dhikr.sequence[stage].$2;
      store.tasbihTotal = store.tasbihTotal + 1;
      if (store.tasbihCount + 1 >= target) {
        store.tasbihCount = 0;
        store.dhikrStage = (stage + 1) % dhikr.sequence.length;
        HapticFeedback.heavyImpact();
      } else {
        store.tasbihCount = store.tasbihCount + 1;
      }
    }
    _pulse.forward(from: 0);
  }

  Future<void> _edit(AppStore store, {Map<String, dynamic>? existing}) async {
    final fields = <String, TextEditingController>{
      'fa': TextEditingController(text: existing?['fa'] as String? ?? ''),
      'ar': TextEditingController(text: existing?['ar'] as String? ?? ''),
      'en': TextEditingController(text: existing?['en'] as String? ?? ''),
      'arabic': TextEditingController(text: existing?['arabic'] as String? ?? ''),
      'meaningFa': TextEditingController(text: existing?['meaningFa'] as String? ?? ''),
      'meaningEn': TextEditingController(text: existing?['meaningEn'] as String? ?? ''),
      'meaningAr': TextEditingController(text: existing?['meaningAr'] as String? ?? ''),
    };
    final formKey = GlobalKey<FormState>();
    final labels = <String, String>{
      'fa': _t('Persian name', 'نام فارسی', 'الاسم الفارسي'),
      'ar': _t('Arabic name', 'نام عربی', 'الاسم العربي'),
      'en': _t('English name', 'نام انگلیسی', 'الاسم بالإنجليزية'),
      'arabic': _t('Arabic text', 'متن عربی', 'النص العربي'),
      'meaningFa': _t('Persian meaning', 'معنی فارسی', 'المعنى الفارسي'),
      'meaningEn': _t('English meaning', 'معنی انگلیسی', 'المعنى بالإنجليزية'),
      'meaningAr': _t('Arabic meaning', 'معنی عربی', 'المعنى العربي'),
    };
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t(existing == null ? 'Add dhikr' : 'Edit dhikr', existing == null ? 'افزودن ذکر' : 'ویرایش ذکر', existing == null ? 'إضافة ذكر' : 'تعديل الذكر')),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in fields.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextFormField(
                        controller: entry.value,
                        maxLines: entry.key == 'arabic' || entry.key.startsWith('meaning') ? 3 : 1,
                        textDirection: entry.key == 'arabic' || entry.key == 'meaningAr' || entry.key == 'ar' ? TextDirection.rtl : null,
                        decoration: InputDecoration(labelText: labels[entry.key], border: const OutlineInputBorder()),
                        validator: (value) => value == null || value.trim().isEmpty ? _t('Required', 'تکمیل این بخش ضروری است', 'هذا الحقل مطلوب') : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(_t('Cancel', 'انصراف', 'إلغاء'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, formKey.currentState?.validate() ?? false), child: Text(_t('Save', 'ذخیره', 'حفظ'))),
        ],
      ),
    );
    if (saved == true) {
      final all = store.customDhikr;
      final id = existing?['id'] as String? ?? 'custom_${DateTime.now().microsecondsSinceEpoch}';
      final data = <String, dynamic>{'id': id, for (final entry in fields.entries) entry.key: entry.value.text.trim()};
      if (existing == null) {
        all.add(data);
      } else {
        final index = all.indexWhere((item) => item['id'] == id);
        if (index >= 0) all[index] = data;
      }
      store.customDhikr = all;
      if (existing == null) _select(store, _Dhikr(id, data['arabic'] as String, data['fa'] as String, data['en'] as String, data['meaningFa'] as String, data['meaningEn'] as String, meaningAr: data['meaningAr'] as String, ar: data['ar'] as String));
    }
    for (final controller in fields.values) {
      controller.dispose();
    }
  }

  Future<void> _customTarget(AppStore store) async {
    final controller = TextEditingController(text: store.tasbihTarget > 0 ? store.tasbihTarget.toString() : '');
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('Custom goal', 'هدف دلخواه', 'هدف مخصص')),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: _t('Number of repetitions', 'تعداد تکرار', 'عدد التكرارات'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(_t('Cancel', 'انصراف', 'إلغاء'))),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed > 0) Navigator.pop(dialogContext, parsed);
            },
            child: Text(_t('Apply', 'اعمال', 'تطبيق')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) {
      store.tasbihTarget = value;
      store.tasbihCount = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final colors = context.c;
    final items = _items();
    final selected = items.firstWhere((item) => item.id == _selected, orElse: () => _Dhikr.defaults[2]);
    final sequence = selected.sequence;
    final stage = sequence.isEmpty ? 0 : store.dhikrStage.clamp(0, sequence.length - 1);
    final target = sequence.isEmpty ? store.tasbihTarget : sequence[stage].$2;
    final arabic = sequence.isEmpty ? selected.arabic : sequence[stage].$1;
    final progress = target <= 0 ? 0.0 : (store.tasbihCount / target).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.sizeOf(context).width < 860 ? (MediaQuery.sizeOf(context).height <= 600 ? 96 : 116) : 0),
          child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxHeight < 640;
          final diameter = tasbihCounterDiameter(
            constraints.maxWidth,
            availableHeight: constraints.maxHeight,
          );
          return Padding(
            padding: EdgeInsets.fromLTRB( compact ? 12 : 18, compact ? 4 : 8, compact ? 12 : 18, compact ? 4 : 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_t('Tasbih', 'ذکرشمار', 'المسبحة'), style: TextStyle(fontSize: compact ? 21 : 25, fontWeight: FontWeight.w800, color: colors.text)),
                    Text('${store.tasbihTotal} ${_t('total counted', 'ذکر ثبت‌شده', 'إجمالي الأذكار')}', style: TextStyle(color: colors.textSecondary, fontSize: 12)),
                  ])),
                  IconButton(tooltip: _t('Add custom dhikr', 'افزودن ذکر دلخواه', 'إضافة ذكر مخصص'), onPressed: () => _edit(store), icon: const Icon(Icons.add_circle_outline_rounded)),
                ]),
                SizedBox(height: compact ? 2 : 4),
                Align(alignment: AlignmentDirectional.centerStart, child: Text(_t('Dhikr library', 'کتابخانه اذکار', 'مكتبة الأذكار'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
                SizedBox(
                  height: compact ? 36 : 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      for (final item in items)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 7),
                          child: Pill(
                            store.languageCode == 'fa' ? item.fa : store.languageCode == 'ar' ? _arabicDhikrName(item.id, item.ar.isNotEmpty ? item.ar : item.fa) : item.en,
                            selected: item.id == selected.id,
                            onTap: () => _select(store, item),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 3 : 6),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 5 : 10),
                  decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(16)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Directionality(textDirection: TextDirection.rtl, child: Text(arabic, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: kArabicFont, fontSize: compact ? 20 : 26, color: colors.text, height: 1.45))),
                    const SizedBox(height: 3),
                    Text(store.languageCode == 'fa' ? selected.meaningFa : store.languageCode == 'ar' ? (selected.meaningAr.isNotEmpty ? selected.meaningAr : _arabicDhikrName(selected.id, selected.ar)) : selected.meaningEn,
                      textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: colors.textSecondary, height: 1.3, fontSize: 12.5)),
                    if (sequence.isNotEmpty) Text('${_t('Step', 'مرحله', 'المرحلة')} ${stage + 1} / ${sequence.length}', style: TextStyle(color: colors.accent, fontWeight: FontWeight.w700, fontSize: 12)),
                  ]),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, available) {
                      final circleSize = math.min(
                        diameter,
                        math.min(available.maxWidth, available.maxHeight),
                      );
                      return Align(
                        alignment: Alignment.bottomCenter,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _increment(store, selected),
                          child: AnimatedBuilder(
                            animation: _pulse,
                            builder: (context, child) => Transform.scale(
                              scale: 1 - 0.025 * math.sin(_pulse.value * math.pi),
                              child: SizedBox.square(
                                dimension: circleSize,
                                child: Stack(alignment: Alignment.center, children: [
                                  Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: SizedBox.expand(
                                      child: CircularProgressIndicator(
                                        value: progress,
                                        strokeWidth: circleSize < 180 ? 7 : 9,
                                        strokeCap: StrokeCap.round,
                                        backgroundColor: colors.surface,
                                        color: colors.accent,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: circleSize * 0.82,
                                    height: circleSize * 0.82,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: colors.surface,
                                      boxShadow: [BoxShadow(color: colors.accent.withValues(alpha: 0.16), blurRadius: 18, offset: const Offset(0, 6))],
                                    ),
                                    alignment: Alignment.center,
                                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                                      Text('${store.tasbihCount}', style: TextStyle(fontSize: circleSize * 0.27, fontWeight: FontWeight.w800)),
                                      Text(target == 0 ? _t('No limit', 'نامحدود', 'بلا حد') : '${_t('of', 'از', 'من')} $target', style: TextStyle(color: colors.textSecondary, fontSize: 12)),
                                    ]),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (sequence.isEmpty)
                  Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 4, children: [
                    for (final value in const [33, 100, 500, 0])
                      Pill(value == 0 ? _t('No limit', 'نامحدود', 'بلا حد') : '$value', selected: store.tasbihTarget == value, onTap: () { store.tasbihTarget = value; store.tasbihCount = 0; }),
                    OutlinedButton.icon(onPressed: () => _customTarget(store), icon: const Icon(Icons.tune_rounded, size: 16), label: Text(_t('Custom goal', 'هدف دلخواه', 'هدف مخصص'))),
                  ]),
                Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
                  TextButton.icon(onPressed: () { store.tasbihCount = 0; store.dhikrStage = 0; }, icon: const Icon(Icons.restart_alt_rounded, size: 18), label: Text(_t('Reset', 'بازنشانی', 'إعادة ضبط'))),
                  if (selected.id.startsWith('custom_'))
                    TextButton.icon(onPressed: () => _edit(store, existing: _custom.firstWhere((item) => item['id'] == selected.id)), icon: const Icon(Icons.edit_outlined, size: 18), label: Text(_t('Edit', 'ویرایش', 'تعديل'))),
                  if (selected.id.startsWith('custom_'))
                    IconButton(tooltip: _t('Delete', 'حذف', 'حذف'), onPressed: () { final all = store.customDhikr..removeWhere((item) => item['id'] == selected.id); store.customDhikr = all; _select(store, _Dhikr.defaults[2]); }, icon: const Icon(Icons.delete_outline_rounded)),
                ]),
                if (selected.id == 'tasbihat_ali')
                  Text(_t('After each obligatory prayer · 4 phrases × 10 = 40', 'پس از هر نماز واجب · چهار ذکر، هرکدام ۱۰ مرتبه، در مجموع ۴۰ مرتبه', 'بعد كل صلاة واجبة · أربعة أذكار × ١٠ = ٤٠'), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: colors.textSecondary, fontSize: 10.5)),
              ],
            ),
          );
          }),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Calendar
// ---------------------------------------------------------------- Calendar

const _monthsFa = ['ژانویه', 'فوریه', 'مارس', 'آوریل', 'مه', 'ژوئن', 'ژوئیه', 'اوت', 'سپتامبر', 'اکتبر', 'نوامبر', 'دسامبر'];
const _monthsAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
const _dowFa = ['د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'];
const _dowAr = ['اث', 'ث', 'أر', 'خ', 'ج', 'س', 'ح'];
const _hijriFa = ['محرم', 'صفر', 'ربیع‌الاول', 'ربیع‌الثانی', 'جمادی‌الاول', 'جمادی‌الثانی', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذی‌القعده', 'ذی‌الحجه'];
const _hijriAr = ['محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'];
String _monthName(int month, String language) => (language == 'fa' ? _monthsFa : language == 'ar' ? _monthsAr : _CalendarScreenState._months)[month - 1];
String _hijriMonthName(int month, String language) => (language == 'fa' ? _hijriFa : language == 'ar' ? _hijriAr : _CalendarScreenState._hijriShort)[month - 1];
List<String> _weekDayNames(String language) => language == 'fa' ? _dowFa : language == 'ar' ? _dowAr : _CalendarScreenState._dow;

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _convert = DateTime.now();

  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  static const _dow = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _hijriShort = ['Muharram', 'Safar', 'Rabi‘ I', 'Rabi‘ II', 'Jumada I', 'Jumada II', 'Rajab', 'Sha‘ban', 'Ramadan', 'Shawwal', 'Dhul-Qa‘dah', 'Dhul-Hijjah'];

  HijriCalendar _h(DateTime d) => hijriOf(d);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final language = context.watch<AppStore>().languageCode;
    HijriCalendar.setLocal('en');
    final first = DateTime(_month.year, _month.month);
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final lead = first.weekday - 1;
    final occasions = Content.I.occasions;
    final today = DateTime.now();
    String? occ(DateTime d) {
      final h = _h(d);
      for (final o in occasions) {
        if (o['m'] == h.hMonth && o['d'] == h.hDay) return localizedField(context, o, 'name');
      }
      return null;
    }

    final hStart = _h(first), hEnd = _h(DateTime(_month.year, _month.month, days));
    final hStartName = _hijriMonthName(hStart.hMonth, language), hEndName = _hijriMonthName(hEnd.hMonth, language);
    final hjr = hStart.hMonth == hEnd.hMonth ? '$hStartName ${hStart.hYear}' : '$hStartName – $hEndName ${hEnd.hYear}';
    final conv = _h(_convert);

    return LargePage(
      title: _toolText(context, 'Hijri calendar', 'تقویم هجری', 'التقويم الهجري'),
      subtitle: hjr,
      maxWidth: 760,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
              child: Column(children: [
                Row(children: [
                  IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)), icon: const Icon(Icons.chevron_left_rounded)),
                  Expanded(child: Text('${_monthName(_month.month, language)} ${_month.year}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                  IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)), icon: const Icon(Icons.chevron_right_rounded)),
                ]),
                Row(children: [for (final d in _weekDayNames(language)) Expanded(child: Center(child: Text(d, style: TextStyle(color: c.textSecondary, fontSize: 12, fontWeight: FontWeight.w700))))]),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: MediaQuery.of(context).size.width < 560 ? 0.8 : 1.15,
                  children: [
                    for (var i = 0; i < lead; i++) const SizedBox(),
                    for (var d = 1; d <= days; d++)
                      Builder(builder: (_) {
                        final date = DateTime(_month.year, _month.month, d);
                        final isToday = date.year == today.year && date.month == today.month && date.day == today.day;
                        final o = occ(date);
                        final hd = _h(date);
                        return Container(
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(color: isToday ? c.accent : (o != null ? c.accent.withValues(alpha: 0.14) : Colors.transparent), borderRadius: BorderRadius.circular(12)),
                          child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text('$d', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: isToday ? c.onAccent : c.text)),
                            Text('${hd.hDay}', style: TextStyle(fontSize: 10.5, color: isToday ? c.onAccent.withValues(alpha: 0.85) : c.textSecondary)),
                          ])),
                        );
                      }),
                  ],
                ),
              ]),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_toolText(context, 'Date converter', 'تبدیل تاریخ', 'تحويل التاريخ'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
                    const SizedBox(height: 6),
                    Text('${_convert.day} ${_monthName(_convert.month, language)} ${_convert.year}', style: TextStyle(color: c.textSecondary)),
                    Text(uiText(context, '${conv.hDay} ${_hijriMonthName(conv.hMonth, language)} ${conv.hYear} AH', '${conv.hDay} ${_hijriMonthName(conv.hMonth, language)} ${conv.hYear} هجری قمری', '${conv.hDay} ${_hijriMonthName(conv.hMonth, language)} ${conv.hYear} هـ'), style: TextStyle(color: c.accent, fontWeight: FontWeight.w800, fontSize: 18)),
                  ]),
                ),
                FilledButton.tonal(
                  onPressed: () async {
                    final d = await showDatePicker(context: context, initialDate: _convert, firstDate: DateTime(1900), lastDate: DateTime(2100));
                    if (d != null) setState(() => _convert = d);
                  },
                  child: Text(_toolText(context, 'Pick date', 'انتخاب تاریخ', 'اختر التاريخ')),
                ),
              ]),
            ),
          ),
        ),
        SliverToBoxAdapter(child: SectionHeader(_toolText(context, 'Occasions', 'مناسبت‌ها', 'المناسبات'))),
        SliverList.builder(
          itemCount: occasions.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
            child: Pressable(
              onTap: occasions[i]['story'] == null ? null : () => openStory(context, occasions[i]['story'] as String),
              radius: 16,
              scale: 0.99,
              hover: false,
              child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  decoration: BoxDecoration(color: c.accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                  child: Column(children: [Text('${occasions[i]['d']}', style: TextStyle(color: c.accent, fontWeight: FontWeight.w800, fontSize: 17)), FittedBox(fit: BoxFit.scaleDown, child: Text(_hijriMonthName(occasions[i]['m'] as int, language), style: TextStyle(color: c.accent, fontSize: 11, fontWeight: FontWeight.w700)))]),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(localizedField(context, occasions[i], 'name'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)), const SizedBox(height: 2), Text(localizedField(context, occasions[i], 'note'), style: TextStyle(color: c.textSecondary, height: 1.4, fontSize: 14)), if (occasions[i]['story'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_toolText(context, 'Read the story  ›', 'خواندن داستان  ›', 'اقرأ القصة  ›'), style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 13)))])),
              ]),
            ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Salah tracker
class SalahScreen extends StatelessWidget {
  const SalahScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppStore>();
    const five = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final log = s.salah;
    final today = todayKey();
    final doneToday = log[today] ?? const [];
    final week = [for (var i = 6; i >= 0; i--) DateTime.now().subtract(Duration(days: i))];
    var streak = 0;
    var d = DateTime.now();
    if ((log[todayKey(d)]?.length ?? 0) < 5) d = d.subtract(const Duration(days: 1));
    while ((log[todayKey(d)]?.length ?? 0) >= 5) {
      streak++;
      d = d.subtract(const Duration(days: 1));
    }
    return LargePage(
      title: _toolText(context, 'Salah tracker', 'پیگیری نمازها', 'متابعة الصلاة'),
      subtitle: uiText(context, '${doneToday.length} of 5 today · $streak day streak', 'امروز ${doneToday.length} از ۵ نماز · $streak روز پیوستگی', 'اليوم ${doneToday.length} من ٥ صلوات · $streak يومًا متتاليًا'),
      maxWidth: 640,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(children: [
              for (final p in five)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Pressable(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      s.toggleSalah(today, p);
                    },
                    radius: 18,
                    scale: 0.98,
                    hover: false,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      decoration: BoxDecoration(color: doneToday.contains(p) ? c.accent.withValues(alpha: 0.16) : c.surface, borderRadius: BorderRadius.circular(18)),
                      child: Row(children: [
                        AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: Icon(doneToday.contains(p) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, key: ValueKey(doneToday.contains(p)), color: doneToday.contains(p) ? c.accent : c.textSecondary, size: 28)),
                        const SizedBox(width: 14),
                        Expanded(child: Text(prayerLabel(p, s.languageCode), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                        Directionality(textDirection: TextDirection.rtl, child: Text(kPrayerArabic[p]!, style: TextStyle(fontFamily: kArabicFont, fontSize: 20, color: c.textSecondary))),
                      ]),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_toolText(context, 'This week', 'این هفته', 'هذا الأسبوع'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
                  const SizedBox(height: 14),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    for (final day in week)
                      Column(children: [
                        Text(_weekDayNames(s.languageCode)[day.weekday - 1], style: TextStyle(color: c.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        for (var k = 0; k < 5; k++)
                          Container(
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: (log[todayKey(day)] ?? const []).contains(five[k]) ? c.accent : c.separator),
                          ),
                      ]),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Quiz
class _Q {
  _Q(this.q, this.opts, this.answer, this.why, {this.ar, this.clue});
  final String q, why;
  final List<String> opts;
  final int answer;
  final String? ar, clue;
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _rng = math.Random();
  List<_Q> _qs = [];
  int _i = 0, _score = 0;
  int? _picked;
  String _mode = 'mixed';
  List<dynamic> _basics = [];

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/data/quiz.json').then((s) => _basics = (jsonDecode(s) as Map)['basics'] as List);
  }

  List<String> _shuffle(List<String> l) => List<String>.of(l)..shuffle(_rng);

  ({List<String> opts, int a}) _options(String correct, Iterable<String> pool) {
    final others = _shuffle(pool.where((x) => x != correct).toSet().toList()).take(3).toList();
    final opts = _shuffle([correct, ...others]);
    return (opts: opts, a: opts.indexOf(correct));
  }

  _Q _names() {
    final n = Content.I.names[_rng.nextInt(Content.I.names.length)];
    final correct = n[1] as String;
    final o = _options(correct, Content.I.names.map((x) => x[1] as String));
    final q = _toolText(context, 'Which Name of Allah is shown?', 'کدام نام خداوند نمایش داده شده است؟', 'ما اسم الله الظاهر؟');
    final why = _toolText(context, '$correct is one of Allah’s beautiful Names.', '$correct یکی از نام‌های نیکوی خداوند است.', '$correct من أسماء الله الحسنى.');
    return _Q(q, o.opts, o.a, why, ar: n[0] as String);
  }

  _Q _surahs() {
    final language = context.read<AppStore>().languageCode;
    final ss = Quran.I.surahs;
    final s = ss[_rng.nextInt(114)];
    final name = language == 'en' ? s.en : s.ar;
    final kind = language == 'en' ? _rng.nextInt(4) : _rng.nextInt(3);
    switch (kind) {
      case 0:
        final o = _options(name, ss.map((x) => language == 'en' ? x.en : x.ar));
        final q = _toolText(context, 'Which surah is number ${s.n} in the Qur’an?', 'کدام سوره شماره ${s.n} در قرآن است؟', 'ما السورة التي رقمها ${s.n} في القرآن؟');
        final why = _toolText(context, 'Surah ${s.n} is ${s.en}.', 'سوره ${s.n} در قرآن قرار دارد.', 'السورة رقم ${s.n} في القرآن هي ${s.ar}.');
        return _Q(q, o.opts, o.a, why);
      case 1:
        final n = s.ayahs.length;
        final set = <String>{'$n'};
        while (set.length < 4) {
          set.add('${math.max(3, n + _rng.nextInt(21) - 10)}');
        }
        final o = _options('$n', set);
        final q = _toolText(context, 'How many verses does Surah $name have?', 'سوره $name چند آیه دارد؟', 'كم عدد آيات سورة $name؟');
        final why = _toolText(context, '$name has $n verses.', 'سوره $name دارای $n آیه است.', 'تحتوي سورة $name على $n آية.');
        return _Q(q, o.opts, o.a, why, ar: language == 'en' ? null : s.ar);
      default:
        final makkah = language == 'fa' ? 'مکه' : language == 'ar' ? 'مكة' : 'Makkah';
        final madinah = language == 'fa' ? 'مدینه' : language == 'ar' ? 'المدينة' : 'Madinah';
        final correct = s.meccan ? makkah : madinah;
        final o = _options(correct, [makkah, madinah]);
        final q = _toolText(context, 'Was Surah $name revealed mainly in Makkah or Madinah?', 'این سوره بیشتر در مکه نازل شده یا مدینه؟', 'هل نزلت سورة $name أساسًا في مكة أم المدينة؟');
        final why = _toolText(context, '$name is classed as ${s.meccan ? 'Makkan' : 'Madinan'}.', '$name از سوره‌های ${s.meccan ? 'مکی' : 'مدنی'} است.', '$name من السور ${s.meccan ? 'المكية' : 'المدنية'}.');
        return _Q(q, o.opts, o.a, why, ar: language == 'en' ? null : s.ar);
    }
  }

  _Q _basicsQ() {
    final b = _basics[_rng.nextInt(_basics.length)] as Map;
    final language = context.read<AppStore>().languageCode;
    final localized = (b[language] as Map?) ?? b;
    final o = (localized['o'] as List).cast<String>();
    final opts = _shuffle(o);
    return _Q(localized['q'] as String, opts, opts.indexOf(o.first), localized['why'] as String);
  }

  String _mask(String sentence, String title) {
    const stop = {'the', 'and', 'prophet', 'story', 'of', 'in', 'with', 'his', 'her', 'a', 'to', 'from'};
    var out = sentence;
    for (final w in title.split(RegExp(r'[^A-Za-z‘’\x27-]+')).where((w) => w.length > 3 && !stop.contains(w.toLowerCase()))) {
      out = out.replaceAll(RegExp(RegExp.escape(w), caseSensitive: false), '…');
    }
    return out;
  }

  _Q _stories() {
    final language = context.read<AppStore>().languageCode;
    String titleFor(Map<String, dynamic> story) => language == 'fa'
        ? (story['faTitle'] as String? ?? '')
        : language == 'ar'
            ? (story['arTitle'] as String? ?? '')
            : (story['title'] as String? ?? '');
    String paragraphFor(Map<String, dynamic> story) {
      final paragraphs = story[language == 'fa' ? 'faP' : language == 'ar' ? 'arP' : 'p'] as List?;
      return paragraphs != null && paragraphs.isNotEmpty ? paragraphs.first.toString() : '';
    }
    final all = Content.I.stories.where((raw) {
      final story = raw.cast<String, dynamic>();
      final title = titleFor(story);
      final paragraph = paragraphFor(story);
      return title.trim().isNotEmpty && paragraph.trim().isNotEmpty &&
          (language == 'en' || (title != story['title'] && paragraph != (story['p'] as List).first));
    }).map((story) => story.cast<String, dynamic>()).toList();
    if (all.isEmpty) return _surahs();
    final st = all[_rng.nextInt(all.length)];
    final clueSource = paragraphFor(st);
    final clue = language == 'en' ? _mask(clueSource, titleFor(st)) : clueSource;
    final shelf = st['shelf'];
    final same = all.where((x) => x['shelf'] == shelf).map(titleFor).toList();
    final title = titleFor(st);
    final o = _options(title, same.length >= 4 ? same : all.map(titleFor));
    final question = _toolText(context, 'Which story begins like this?', 'این آغاز کدام داستان است؟', 'بأي قصة تبدأ هذه الفقرة؟');
    final why = _toolText(context, 'This is “$title”, in the Stories section.', 'این بخش از داستان «$title» است.', 'هذا مقتطف من قصة «$title» في قسم القصص.');
    return _Q(question, o.opts, o.a, why, clue: clue);
  }

  void _start(String mode) {
    final kinds = mode == 'mixed' ? ['names', 'surahs', 'basics', 'stories', 'basics', 'surahs', 'names', 'basics', 'stories', 'surahs'] : List.filled(10, mode);
    final seen = <String>{};
    final qs = <_Q>[];
    for (final k in kinds) {
      for (var t = 0; t < 12; t++) {
        final q = switch (k) { 'names' => _names(), 'surahs' => _surahs(), 'basics' => _basicsQ(), _ => _stories() };
        if (seen.add('${q.q}${q.ar}${q.clue}')) {
          qs.add(q);
          break;
        }
      }
    }
    setState(() {
      _mode = mode;
      _qs = qs;
      _i = 0;
      _score = 0;
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final store = context.watch<AppStore>();
    final done = _qs.isNotEmpty && _i >= _qs.length;
    return LargePage(
      title: _toolText(context, 'Quiz', 'آزمون', 'اختبار'),
      subtitle: _toolText(context, 'Ten questions at a time', 'هر بار ده پرسش', 'عشرة أسئلة في كل مرة'),
      maxWidth: 680,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in const [('mixed', 'Mixed'), ('names', 'Names of Allah'), ('surahs', 'Surahs'), ('basics', 'Basics and the Sira'), ('stories', 'Stories')])
                Pill(m.$2, selected: _qs.isNotEmpty && _mode == m.$1, onTap: () => _start(m.$1)),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: _qs.isEmpty
                  ? _card(c, key: 'intro', children: [
                      Text(_toolText(context, 'Ready?', 'آماده‌اید؟', 'هل أنت مستعد؟'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(_toolText(context, 'Pick a topic above to begin. The questions come from the Names of Allah, the surahs, the stories and the basics of the faith.', 'برای شروع، یکی از موضوع‌های بالا را انتخاب کنید. پرسش‌ها درباره نام‌های خداوند، سوره‌ها، داستان‌ها و مبانی دین هستند.', 'اختر موضوعًا أعلاه للبدء. الأسئلة من أسماء الله والسور والقصص وأساسيات الدين.'), style: TextStyle(color: c.textSecondary, height: 1.45)),
                      if (store.quizBest > 0) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_toolText(context, 'Best score: ${store.quizBest}/10', 'بهترین امتیاز: ${store.quizBest} از ۱۰', 'أفضل نتيجة: ${store.quizBest} من ١٠'), style: TextStyle(color: c.accent, fontWeight: FontWeight.w700))),
                    ])
                  : done
                      ? _card(c, key: 'done', children: [
                          Text('$_score / ${_qs.length}', style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: c.accent)),
                          const SizedBox(height: 6),
                          Text(_toolText(context, _score >= 9 ? 'Excellent, mashaAllah.' : _score >= 6 ? 'Good work. Keep learning.' : 'Every question teaches something. Try again.', _score >= 9 ? 'آفرین، ماشاءالله.' : _score >= 6 ? 'خوب بود؛ به یادگیری ادامه دهید.' : 'هر پرسش فرصتی برای یادگیری است. دوباره تلاش کنید.', _score >= 9 ? 'ممتاز، ما شاء الله.' : _score >= 6 ? 'عمل جيد، واصل التعلم.' : 'كل سؤال فرصة للتعلم. حاول مرة أخرى.'), style: const TextStyle(fontSize: 17)), 
                          const SizedBox(height: 14),
                          FilledButton(onPressed: () => _start(_mode), style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.onAccent), child: Text(_toolText(context, 'Play again', 'دوباره بازی کنید', 'العب مرة أخرى'))),
                        ])
                      : _question(c),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(IqraColors c, {required String key, required List<Widget> children}) => Container(
        key: ValueKey(key),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _question(IqraColors c) {
    final q = _qs[_i];
    return _card(c, key: 'q$_i', children: [
      Text(_toolText(context, 'Question ${_i + 1} of ${_qs.length}', 'پرسش ${_i + 1} از ${_qs.length}', 'السؤال ${_i + 1} من ${_qs.length}'), style: TextStyle(color: c.textSecondary, fontSize: 13, fontWeight: FontWeight.w700)), 
      const SizedBox(height: 8),
      Text(q.q, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.3)),
      if (q.ar != null) Padding(padding: const EdgeInsets.only(top: 10), child: Directionality(textDirection: TextDirection.rtl, child: Text(q.ar!, style: TextStyle(fontFamily: kArabicFont, fontSize: 34, color: c.text)))),
      if (q.clue != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text('“${q.clue}”', style: TextStyle(color: c.textSecondary, fontSize: 16, height: 1.5, fontStyle: FontStyle.italic))),
      const SizedBox(height: 14),
      for (var k = 0; k < q.opts.length; k++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Pressable(
            onTap: _picked != null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _picked = k;
                      if (k == q.answer) _score++;
                    });
                  },
            radius: 14,
            scale: 0.98,
            hover: false,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: _picked == null ? c.bg : (k == q.answer ? Colors.green.withValues(alpha: 0.2) : (k == _picked ? Colors.red.withValues(alpha: 0.2) : c.bg)),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _picked != null && k == q.answer ? Colors.green : c.separator),
              ),
              child: Row(children: [
                Expanded(child: Text(q.opts[k], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                if (_picked != null && k == q.answer) const Icon(Icons.check_circle_rounded, color: Colors.green),
                if (_picked == k && k != q.answer) const Icon(Icons.cancel_rounded, color: Colors.redAccent),
              ]),
            ),
          ),
        ),
      if (_picked != null) ...[
        const SizedBox(height: 10),
        Text(q.why, style: TextStyle(color: c.textSecondary, height: 1.45)),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () {
            final store = context.read<AppStore>();
            setState(() {
              _i++;
              _picked = null;
            });
            if (_i >= _qs.length && _score > store.quizBest) store.quizBest = _score;
          },
          style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.onAccent),
          child: Text(_i + 1 >= _qs.length ? _toolText(context, 'See score', 'مشاهده نتیجه', 'عرض النتيجة') : _toolText(context, 'Next', 'بعدی', 'التالي')),
        ),
      ],
    ]);
  }
}

// ---------------------------------------------------------------- Zakat
class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});

  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  final _f = {for (final k in ['cash', 'gold', 'silver', 'invest', 'business', 'debts', 'goldPrice']) k: TextEditingController()};

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(String k) => double.tryParse(_f[k]!.text.replaceAll(',', '').trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final goldValue = _v('gold') * _v('goldPrice');
    final total = _v('cash') + goldValue + _v('silver') + _v('invest') + _v('business') - _v('debts');
    final nisab = 85 * _v('goldPrice'); // the gold nisab: 85 g
    final due = _v('goldPrice') > 0 && total >= nisab ? total * 0.025 : 0.0;

    Widget field(String key, String label, {String? hint}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: TextField(
            controller: _f[key],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: label, hintText: hint, filled: true, fillColor: c.surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
          ),
        );

    return LargePage(
      title: _toolText(context, 'Zakat', 'زکات', 'الزكاة'),
      subtitle: _toolText(context, '2.5% of wealth held for a year, above the nisab', '۲٫۵ درصد از داراییِ مازاد بر نصاب که یک سال نزد شما مانده است', '٢٫٥٪ من المال الذي بلغ النصاب ومضى عليه عام كامل'),
      maxWidth: 640,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(children: [
              field('goldPrice', _toolText(context, 'Gold price per gram', 'قیمت هر گرم طلا', 'سعر غرام الذهب'), hint: _toolText(context, 'Needed for the nisab (85 g of gold)', 'برای محاسبه نصاب ۸۵ گرم طلا لازم است', 'يلزم لحساب النصاب (٨٥ غرامًا من الذهب)')),
              field('cash', _toolText(context, 'Cash and savings', 'وجه نقد و پس‌انداز', 'النقد والمدخرات')),
              field('gold', _toolText(context, 'Gold you own (grams)', 'طلای شما (گرم)', 'الذهب الذي تملكه (غرامًا)')),
              field('silver', _toolText(context, 'Silver (value)', 'ارزش نقره', 'قيمة الفضة')),
              field('invest', _toolText(context, 'Investments and shares', 'سرمایه‌گذاری‌ها و سهام', 'الاستثمارات والأسهم')),
              field('business', _toolText(context, 'Business goods and money owed', 'کالاهای تجاری و مطالبات', 'البضائع التجارية والأموال المستحقة لك')),
              field('debts', _toolText(context, 'Debts you owe now', 'بدهی‌های فعلی شما', 'الديون المستحقة عليك')),
              const SizedBox(height: 12),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: c.accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(22)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_toolText(context, 'Net wealth: ${total.toStringAsFixed(2)}', 'خالص دارایی: ${total.toStringAsFixed(2)}', 'صافي الثروة: ${total.toStringAsFixed(2)}'), style: TextStyle(color: c.textSecondary, fontSize: 14.5)), 
                  Text(_toolText(context, 'Nisab (85 g gold): ${nisab.toStringAsFixed(2)}', 'نصاب (۸۵ گرم طلا): ${nisab.toStringAsFixed(2)}', 'النصاب (٨٥ غرامًا من الذهب): ${nisab.toStringAsFixed(2)}'), style: TextStyle(color: c.textSecondary, fontSize: 14.5)), 
                  const SizedBox(height: 10),
                  Text(_toolText(context, 'Zakat due', 'زکات واجب', 'الزكاة المستحقة'), style: TextStyle(color: c.accent, fontWeight: FontWeight.w800)), 
                  Text(due.toStringAsFixed(2), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(_toolText(context, _v('goldPrice') == 0 ? 'Enter the gold price to compare with the nisab.' : (due == 0 ? 'Your wealth is below the nisab, so zakat is not due.' : 'Pay this to those who deserve it (9:60).'), _v('goldPrice') == 0 ? 'برای مقایسه با نصاب، قیمت طلا را وارد کنید.' : (due == 0 ? 'دارایی شما به حد نصاب نرسیده است؛ بنابراین زکات واجب نیست.' : 'این مبلغ را به افراد واجد شرایط بپردازید (توبه، ۶۰).'), _v('goldPrice') == 0 ? 'أدخل سعر الذهب للمقارنة بالنصاب.' : (due == 0 ? 'ثروتك أقل من النصاب، لذلك لا تجب الزكاة.' : 'ادفع هذا للمستحقين (التوبة، ٦٠).')), style: TextStyle(color: c.textSecondary, height: 1.4)), 
                ]),
              ),
              const SizedBox(height: 10),
              Text(_toolText(context, 'A simple estimate only. For gold, silver and special cases, ask a scholar.', 'این محاسبه تقریبی است. برای طلا، نقره و موارد خاص با کارشناس دینی مشورت کنید.', 'هذا تقدير تقريبي فقط. في مسائل الذهب والفضة والحالات الخاصة، استشر عالمًا.'), style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
            ]),
          ),
        ),
      ],
    );
  }
}
