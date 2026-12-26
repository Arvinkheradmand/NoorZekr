import 'dart:async';

import 'package:flutter/material.dart';
import '../l10n.dart';
import 'package:provider/provider.dart';

import '../../core/prayer.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../page_scaffold.dart';
import '../widgets.dart';
import 'city_picker.dart';
import 'qibla_screen.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final store = context.watch<AppStore>();
    final place = store.place;
    if (place == null) {
      return LargePage(title: uiText(context, 'Prayer times', 'اوقات نماز', 'أوقات الصلاة'), slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.location_city_rounded, size: 56, color: c.accent),
                const SizedBox(height: 14),
                Text(uiText(context, 'Choose your city', 'شهر خود را انتخاب کنید', 'اختر مدينتك'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(uiText(context, 'Prayer times and the qibla are worked out on your device from your city. Nothing is sent anywhere.', 'اوقات نماز و جهت قبله بر اساس شهر شما روی دستگاه محاسبه می‌شوند و هیچ اطلاعاتی ارسال نمی‌شود.', 'تُحسب مواقيت الصلاة واتجاه القبلة على جهازك اعتمادًا على مدينتك، ولا تُرسل أي بيانات إلى أي جهة.'), textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary, height: 1.45)),
                const SizedBox(height: 18),
                FilledButton(onPressed: () => pickCity(context), style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.onAccent, shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14)), child: Text(uiText(context, 'Choose city', 'انتخاب شهر', 'اختر المدينة'))),
              ]),
            ),
          ),
        ),
      ]);
    }
    final times = store.prayersOn();
    final next = store.upcoming();
    final left = next.at.difference(DateTime.now().toUtc());
    final bearing = qiblaBearing(place.lat, place.lon);
    final dist = distanceToKaabaKm(place.lat, place.lon);
    final method = kPrayerMethods.firstWhere((m) => m.id == store.prayerMethod, orElse: () => kPrayerMethods.first);
    final methodDetails = method.ishaMinutes > 0
        ? uiText(context, '(Isha ${method.ishaMinutes} minutes after Maghrib)', '(عشا ${method.ishaMinutes} دقیقه پس از مغرب)', '(العشاء بعد المغرب بـ ${method.ishaMinutes} دقيقة)')
        : uiText(context, '(Fajr ${method.fajr}°, Isha ${method.isha}°)', '(فجر ${method.fajr}°، عشا ${method.isha}°)', '(الفجر ${method.fajr}°، العشاء ${method.isha}°)');
    final methodLabel = method.localizedName(store.languageCode);
    final methodDescription = uiText(
      context,
      'Calculated on your device for ${place.name} using $methodLabel $methodDetails. They are estimates: if your mosque publishes a timetable, use “Adjust minutes” to match it.',
      'اوقات نماز برای ${place.name} با روش $methodLabel روی دستگاه شما محاسبه می‌شوند $methodDetails. این زمان‌ها تقریبی‌اند؛ اگر مسجد محل شما جدول اوقات دارد، با گزینه «تنظیم دقیقه‌ها» آن‌ها را هماهنگ کنید.',
      'تُحسب أوقات الصلاة على جهازك لمدينة ${place.name} باستخدام $methodLabel $methodDetails. هذه الأوقات تقديرية؛ إذا كان لمسجدك جدول معتمد، فاستخدم «ضبط الدقائق» لمطابقتها.',
    );
    return LargePage(
      title: uiText(context, 'Prayer times', 'اوقات نماز', 'أوقات الصلاة'),
      subtitle: '${place.name}${place.country.isEmpty ? '' : ', ${place.country}'}',
      maxWidth: 760,
      actions: [IconButton(onPressed: () => pickCity(context), icon: Icon(Icons.edit_location_alt_rounded, color: c.accent), tooltip: uiText(context, 'Change city', 'تغییر شهر', 'تغيير المدينة'))],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: ColorTile(
              seed: 5,
              height: 176,
              radius: 24,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(store.languageCode == 'fa' ? 'نماز بعدی · ${prayerLabel(next.key, store.languageCode)}' : store.languageCode == 'ar' ? 'الصلاة التالية · ${prayerLabel(next.key, store.languageCode)}' : 'NEXT · ${prayerLabel(next.key, store.languageCode).toUpperCase()}', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w800, letterSpacing: 1.3, fontSize: 12)),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${left.inHours.toString().padLeft(2, '0')}:${(left.inMinutes % 60).toString().padLeft(2, '0')}:${(left.inSeconds % 60).toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()]),
                    ),
                  ),
                  Text(uiText(context, 'at ${clockText(next.at, place, h24: store.clock24)}', 'در ساعت ${clockText(next.at, place, h24: store.clock24)}', 'في الساعة ${clockText(next.at, place, h24: store.clock24)}'), style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 15)),
                ]),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Container(
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                for (var i = 0; i < kPrayerKeys.length; i++) ...[
                  if (i > 0) const Divider1(indent: 18),
                  Builder(builder: (_) {
                    final k = kPrayerKeys[i];
                    final isNext = k == next.key;
                    final icon = Icon(k == 'sunrise' ? Icons.wb_twilight_rounded : Icons.circle, size: k == 'sunrise' ? 20 : 10, color: isNext ? c.accent : c.textSecondary);
                    final name = Text(prayerLabel(k, store.languageCode), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5, fontWeight: isNext ? FontWeight.w800 : FontWeight.w600, color: isNext ? c.accent : c.text));
                    final arabic = Directionality(textDirection: TextDirection.rtl, child: Text(kPrayerArabic[k]!, style: TextStyle(fontFamily: kArabicFont, color: c.textSecondary, fontSize: 17)));
                    final time = Text(clockText(times[k]!, place, h24: store.clock24), style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: isNext ? c.accent : c.text, fontFeatures: const [FontFeature.tabularFigures()]));
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: LayoutBuilder(builder: (context, box) {
                        if (box.maxWidth < 280) {
                          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Row(children: [icon, const SizedBox(width: 10), Expanded(child: name), const SizedBox(width: 8), time]),
                            Padding(padding: const EdgeInsets.only(top: 4, left: 24), child: Align(alignment: AlignmentDirectional.centerStart, child: arabic)),
                          ]);
                        }
                        return Row(children: [
                          icon,
                          const SizedBox(width: 14),
                          Expanded(child: name),
                          arabic,
                          const SizedBox(width: 18),
                          time,
                        ]);
                      }),
                    );
                  }),
                ],
              ]),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Pressable(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QiblaScreen())),
              radius: 20,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  SizedBox(width: 92, height: 92, child: QiblaDial(heading: null, bearing: bearing, aligned: false, accent: c.accent, good: c.accent, text: c.text, dim: c.textSecondary, surface: c.bg)),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(uiText(context, 'Qibla', 'قبله', 'القبلة'), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('${bearing.toStringAsFixed(1)}° ${compassLabel(bearing, store.languageCode)}', style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 15.5)),
                      Text(uiText(context, '${dist.round()} km to the Ka‘bah', '${dist.round()} کیلومتر تا کعبه', '${dist.round()} كم إلى الكعبة'), style: TextStyle(color: c.textSecondary)),
                      const SizedBox(height: 6),
                      Text(uiText(context, 'Open the compass', 'بازکردن قطب‌نما', 'فتح البوصلة'), style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 13.5)),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                ]),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
              child: Material(
                type: MaterialType.transparency,
                child: Column(children: [
                Row(children: [
                  Text(uiText(context, 'Method', 'روش محاسبه', 'طريقة الحساب'), style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: method.id,
                        dropdownColor: c.surface,
                        alignment: Alignment.centerRight,
                        items: [for (final m in kPrayerMethods) DropdownMenuItem(value: m.id, child: Text(m.localizedName(store.languageCode), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)))],
                        onChanged: (v) => v == null ? null : store.prayerMethod = v,
                      ),
                    ),
                  ),
                ]),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(uiText(context, 'Hanafi Asr (later)', 'عصر حنفی (دیرتر)', 'العصر الحنفي (متأخر)')), value: store.hanafi, onChanged: (v) => store.hanafi = v),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(uiText(context, '24-hour clock', 'ساعت ۲۴ ساعته', 'ساعة بنظام ٢٤ ساعة')), value: store.clock24, onChanged: (v) => store.clock24 = v),
                const Divider1(),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Text(uiText(context, 'Adjust minutes', 'تنظیم دقیقه‌ها', 'ضبط الدقائق'), style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(uiText(context, 'Match your local mosque timetable. Hold a button for 5 minutes, tap the number to type it.', 'با جدول اوقات مسجد محل هماهنگ کنید. برای تغییر پنج‌دقیقه‌ای دکمه را نگه دارید یا روی عدد بزنید و مقدار را وارد کنید.', 'طابق جدول مسجد المحلي. اضغط مطولًا لتغيير خمس دقائق، أو اضغط الرقم لإدخال القيمة.'), style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
                  children: [
                    for (final k in kPrayerKeys) _AdjustRow(k: k, store: store),
                    const SizedBox(height: 6),
                  ],
                ),
              ]),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 14, 26, 0),
            child: Text(
              methodDescription,
              style: TextStyle(color: c.textSecondary, fontSize: 12.5, height: 1.45),
            ),
          ),
        ),
      ],
    );
  }
}

class _AdjustRow extends StatelessWidget {
  const _AdjustRow({required this.k, required this.store});
  final String k;
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final v = store.prayerAdjust[k] ?? 0;
    // tap a button for one minute, hold it for five; tap the number to type any value
    Widget step(IconData icon, int d) => GestureDetector(
          onLongPress: () => store.setPrayerAdjust(k, v + d * 5),
          child: IconButton(visualDensity: VisualDensity.compact, onPressed: v + d < -kMaxPrayerAdjust || v + d > kMaxPrayerAdjust ? null : () => store.setPrayerAdjust(k, v + d), icon: Icon(icon)),
        );
    return Row(children: [
      Expanded(child: Text(prayerLabel(k, store.languageCode), style: const TextStyle(fontSize: 15))),
      step(Icons.remove_circle_outline_rounded, -1),
      InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _type(context),
        child: SizedBox(width: 72, height: 36, child: Center(child: Text(v == 0
            ? uiText(context, '0 min', '۰ دقیقه', '٠ دقيقة')
            : uiText(context, '${v > 0 ? '+' : ''}$v min', '${v > 0 ? '+' : ''}$v دقیقه', '${v > 0 ? '+' : ''}$v دقيقة'), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: v == 0 ? c.textSecondary : c.accent)))),
      ),
      step(Icons.add_circle_outline_rounded, 1),
    ]);
  }

  Future<void> _type(BuildContext context) async {
    final ctl = TextEditingController(text: '${store.prayerAdjust[k] ?? 0}');
    final faName = prayerLabel(k, 'fa');
    final arName = prayerLabel(k, 'ar');
    final got = await showDialog<int>(
      context: context,
      builder: (ctx) {
        void done() => Navigator.pop(ctx, int.tryParse(ctl.text.trim().replaceFirst('+', '')));
        return AlertDialog(
          title: Text(uiTextFor(store.languageCode, 'Move ${kPrayerNames[k]!}', 'تنظیم $faName', 'تعديل $arName')),
          content: TextField(
            controller: ctl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            decoration: InputDecoration(labelText: uiTextFor(store.languageCode, 'Minutes (−$kMaxPrayerAdjust to +$kMaxPrayerAdjust)', 'دقیقه (از −$kMaxPrayerAdjust تا +$kMaxPrayerAdjust)', 'الدقائق (من −$kMaxPrayerAdjust إلى +$kMaxPrayerAdjust)'), helperText: uiTextFor(store.languageCode, 'Negative is earlier, positive is later', 'عدد منفی یعنی زودتر و عدد مثبت یعنی دیرتر', 'السالب يعني وقتًا أبكر والموجب يعني وقتًا متأخرًا')),
            onSubmitted: (_) => done(),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(uiTextFor(store.languageCode, 'Cancel', 'انصراف', 'إلغاء'))),
            TextButton(onPressed: () => Navigator.pop(ctx, 0), child: Text(uiTextFor(store.languageCode, 'Reset', 'بازنشانی', 'إعادة ضبط'))),
            FilledButton(onPressed: done, child: Text(uiTextFor(store.languageCode, 'Set', 'ثبت', 'تعيين'))),
          ],
        );
      },
    );
    if (got != null) store.setPrayerAdjust(k, got);
  }
}
