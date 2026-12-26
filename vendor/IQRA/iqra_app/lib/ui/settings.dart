import 'dart:io' show File, Platform;

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/phone.dart';
import '../core/media_session.dart';
import '../core/adhan.dart';
import '../core/audio.dart';
import '../core/notify.dart';
import '../core/prayer.dart';
import '../core/quran.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/updates.dart';
import 'downloads_screen.dart';
import 'page_scaffold.dart';
import 'plan_screen.dart';
import 'theme_wave.dart';
import 'tools/prayer_screen.dart';
import 'widgets.dart';
import 'l10n.dart';

String _settingsText(AppStore store, String en, String fa, String ar) {
  switch (store.languageCode) {
    case 'fa':
      return fa;
    case 'ar':
      return ar;
    default:
      return en;
  }
}

String _adhanName(AppStore store, String name) {
  const fa = {'Madinah': 'مدینه', 'Casablanca': 'کازابلانکا', 'Ramadan': 'رمضان', 'Calm': 'آرام', 'Classic': 'کلاسیک'};
  const ar = {'Madinah': 'المدينة', 'Casablanca': 'الدار البيضاء', 'Ramadan': 'رمضان', 'Calm': 'هادئ', 'Classic': 'كلاسيكي'};
  return _settingsText(store, name, fa[name] ?? name, ar[name] ?? name);
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppStore>();
    final up = context.watch<UpdateChecker>();
    Widget group(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.fromLTRB(6, 0, 0, 8), child: Text(title.toUpperCase(), style: TextStyle(color: c.textSecondary, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.8))),
            Container(decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)), padding: const EdgeInsets.symmetric(vertical: 4), child: Material(type: MaterialType.transparency, child: Column(children: children))),
          ]),
        );
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

    return LargePage(
      title: _settingsText(s, 'Settings', 'تنظیمات', 'الإعدادات'),
      maxWidth: 760,
      slivers: [
        SliverToBoxAdapter(
          child: group(_settingsText(s, 'Language', 'زبان', 'اللغة'), [
            ListTile(
              title: Text(_settingsText(s, 'Interface language', 'زبان برنامه', 'لغة التطبيق')),
              subtitle: Text(s.languageCode == 'fa' ? 'فارسی' : s.languageCode == 'ar' ? 'العربية' : 'English'),
              trailing: DropdownButton<String>(
                value: s.languageCode,
                items: [
                  DropdownMenuItem(value: 'en', child: Text(_settingsText(s, 'English', 'انگلیسی', 'الإنجليزية'))),
                  DropdownMenuItem(value: 'fa', child: Text('فارسی')),
                  DropdownMenuItem(value: 'ar', child: Text('العربية')),
                ],
                onChanged: (value) {
                  if (value != null) s.languageCode = value;
                },
              ),
            ),
          ]),
        ),
        SliverToBoxAdapter(
          child: group(_settingsText(s, 'Theme', 'ظاهر', 'المظهر'), [
            Builder(builder: (context) {
              final dark = resolveTheme(s.theme, MediaQuery.platformBrightnessOf(context)).colors.dark;
              return ListTile(
                title: Text(_settingsText(s, 'Dark mode', 'حالت تاریک', 'الوضع الداكن')),
                subtitle: Text(dark ? _settingsText(s, 'On. Tap to go back to a light look.', 'روشن است؛ برای بازگشت به ظاهر روشن لمس کنید.', 'مفعّل؛ اضغط للعودة إلى المظهر الفاتح.') : _settingsText(s, 'Off. Tap for a dark look that is easier on the eyes at night.', 'خاموش است؛ برای فعال‌کردن حالت تاریک لمس کنید.', 'معطّل؛ اضغط لتفعيل الوضع الداكن المريح للعينين ليلًا.')),
                trailing: const ThemeToggleButton(),
                onTap: () => ThemeWave.run(context, () => s.toggleDark(MediaQuery.platformBrightnessOf(context))),
              );
            }),
            const Divider1(indent: 16),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(spacing: 12, runSpacing: 12, children: [
                _ThemeChip(id: 'auto', name: _settingsText(s, 'Auto', 'خودکار', 'تلقائي'), colors: resolveTheme('auto', MediaQuery.platformBrightnessOf(context)).colors, selected: s.theme == 'auto', onTap: () => s.theme = 'auto'),
                for (final t in kThemes) _ThemeChip(id: t.id, name: localizedThemeName(context, t), colors: t.colors, selected: s.theme == t.id, onTap: () => s.theme = t.id),
              ]),
            ),
            const Divider1(indent: 16),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_settingsText(s, 'Accent colour', 'رنگ تأکیدی', 'اللون المميز'), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final a in kAccents)
                    GestureDetector(
                      onTap: () => s.accent = a.$2?.toARGB32() ?? 0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: a.$2 ?? c.surfaceAlt,
                          border: Border.all(color: (s.accent == (a.$2?.toARGB32() ?? 0)) ? c.text : Colors.transparent, width: 2.5),
                        ),
                        child: a.$2 == null ? Icon(Icons.auto_awesome_rounded, size: 14, color: c.textSecondary) : null,
                      ),
                    ),
                ]),
              ]),
            ),
            SwitchListTile(title: Text(_settingsText(s, 'Quick access button', 'دکمه دسترسی سریع', 'زر الوصول السريع')), subtitle: Text(_settingsText(s, 'A small floating button on every screen of the phone: light/dark, search, home and settings. Drag it where you like.', 'دکمه شناور کوچکی در همه صفحه‌های گوشی برای تغییر حالت روشن و تاریک، جستجو، خانه و تنظیمات. آن را به محل دلخواه بکشید.', 'زر عائم صغير في كل شاشة على الهاتف للتبديل بين الوضعين الفاتح والداكن والبحث والرئيسية والإعدادات. اسحبه إلى المكان الذي تريده.')), value: s.uiInt('qa', 1) == 1, onChanged: (v) => s.setUiInt('qa', v ? 1 : 0)),
            SwitchListTile(title: Text(_settingsText(s, 'Gentle animations', 'پویانمایی نرم', 'حركات سلسة')), subtitle: Text(_settingsText(s, 'Cards glide in, pages turn smoothly', 'کارت‌ها نرم ظاهر می‌شوند و صفحه‌ها روان ورق می‌خورند', 'تظهر البطاقات بسلاسة وتتقلب الصفحات بانسيابية')), value: s.motion, onChanged: (v) => s.motion = v),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_settingsText(s, 'Visual effects', 'جلوه‌های بصری', 'التأثيرات البصرية'), style: TextStyle(fontSize: 16)),
                const SizedBox(height: 2),
                Text(_settingsText(s, 'Automatic keeps everything smooth by itself and drops the fancy reveals on a device that struggles. Light is the smoothest on older hardware. Full adds the frosted-glass blur on a computer with a good graphics chip.', 'حالت خودکار با توجه به توان دستگاه، جلوه‌های سنگین را کاهش می‌دهد. حالت سبک برای سخت‌افزار قدیمی روان‌تر است. حالت کامل، افکت شیشه مات را روی رایانه‌های دارای گرافیک مناسب فعال می‌کند.', 'يضبط الوضع التلقائي الأداء ويقلل المؤثرات على الأجهزة الضعيفة. الوضع الخفيف هو الأكثر سلاسة على الأجهزة القديمة. يضيف الوضع الكامل تأثير الزجاج الضبابي على الحواسيب ذات معالج رسومي جيد.'), style: TextStyle(color: c.textSecondary, fontSize: 13)),
                const SizedBox(height: 10),
                Segmented(items: [_settingsText(s, 'Automatic', 'خودکار', 'تلقائي'), _settingsText(s, 'Full', 'کامل', 'كامل'), _settingsText(s, 'Light', 'سبک', 'خفيف')], index: s.effects.clamp(0, 2), onChanged: (i) => s.effects = i),
              ]),
            ),
          ]),
        ),
        SliverToBoxAdapter(
          child: group(_settingsText(s, 'Reading', 'مطالعه قرآن', 'القراءة'), [
            ListTile(
              title: Text(_settingsText(s, 'Translation', 'ترجمه', 'الترجمة')),
              subtitle: Text(localizedTranslationName(context, Quran.I.translations.firstWhere((t) => t.id == s.translationId, orElse: () => Quran.I.translations.first))),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _pickTranslation(context),
            ),
            SwitchListTile(title: Text(_settingsText(s, 'Show translation under verses', 'نمایش ترجمه زیر آیه‌ها', 'عرض الترجمة أسفل الآيات')), value: s.showTranslation, onChanged: (v) => s.showTranslation = v),
            ListTile(title: Text(_settingsText(s, 'Arabic text size', 'اندازه متن عربی', 'حجم النص العربي')), subtitle: Slider(min: 22, max: 48, value: s.arabicSize.clamp(22, 48), onChanged: (v) => s.arabicSize = v)),
            ListTile(title: Text(_settingsText(s, 'Translation text size', 'اندازه متن ترجمه', 'حجم نص الترجمة')), subtitle: Slider(min: 13, max: 26, value: s.translationSize.clamp(13, 26), onChanged: (v) => s.translationSize = v)),
            SwitchListTile(title: Text(_settingsText(s, 'Open the mushaf page view', 'نمایش صفحه مصحف', 'فتح عرض صفحات المصحف')), subtitle: Text(_settingsText(s, 'Otherwise opens verse by verse', 'در غیر این صورت آیه‌ها جداگانه نمایش داده می‌شوند', 'وإلا فستُعرض الآيات واحدةً تلو الأخرى')), value: s.mushafView, onChanged: (v) => s.mushafView = v),
            ListTile(title: Text(_settingsText(s, 'Khatam plan', 'برنامه ختم قرآن', 'خطة ختم القرآن')), subtitle: Text(s.plan == null ? _settingsText(s, 'Finish the Qur’an in a time you choose', 'قرآن را در مدت دلخواه خود ختم کنید', 'اختم القرآن خلال المدة التي تختارها') : _settingsText(s, 'A plan is in progress', 'یک برنامه در حال اجراست', 'هناك خطة قيد التنفيذ')), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => push(const PlanScreen())),
          ]),
        ),
        SliverToBoxAdapter(
          child: group(_settingsText(s, 'Audio', 'صوت', 'الصوت'), [
            ListTile(
              title: Text(_settingsText(s, 'Reciter', 'قاری', 'القارئ')),
              subtitle: Text(localizedReciterName(context, s.reciter)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _pickReciter(context),
            ),
            SwitchListTile(title: Text(_settingsText(s, 'Continue to the next surah', 'ادامه پخش با سوره بعدی', 'المتابعة إلى السورة التالية')), value: s.continuous, onChanged: (v) => s.continuous = v),
            SwitchListTile(title: Text(_settingsText(s, 'Play surahs as one connected recording', 'پخش پیوسته سوره‌ها در یک فایل', 'تشغيل السور كتسجيل متصل واحد')), subtitle: Text(_settingsText(s, 'No pauses between verses, as the reciter delivered it. Needs an internet connection; reciters without a full recording, and repeating a verse, use the verse files.', 'بدون مکث میان آیه‌ها، مطابق اجرای قاری. به اینترنت نیاز دارد؛ برای قاریانی که فایل کامل ندارند و هنگام تکرار آیه، از فایل‌های جداگانه آیات استفاده می‌شود.', 'من دون توقف بين الآيات كما قرأها القارئ. يتطلب اتصالًا بالإنترنت؛ ويُستخدم صوت الآيات المنفصل للقارئين الذين لا تتوفر لهم تسجيلات كاملة وعند تكرار آية.')), value: s.wholeSurah, onChanged: (v) => s.wholeSurah = v),
            if (Platform.isAndroid) const _PhoneControlsTile(),
            ListTile(title: Text(_settingsText(s, 'Downloads', 'دریافت‌ها', 'التنزيلات')), subtitle: Text(_settingsText(s, 'Recitations and tafsir for offline use', 'تلاوت‌ها و تفسیر برای استفاده آفلاین', 'التلاوات والتفسير للاستخدام دون اتصال')), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => push(const DownloadsScreen())),
          ]),
        ),
        SliverToBoxAdapter(
          child: group(_settingsText(s, 'Prayer', 'نماز', 'الصلاة'), [
            ListTile(
              title: Text(_settingsText(s, 'City and calculation', 'شهر و روش محاسبه', 'المدينة وطريقة الحساب')),
              subtitle: Text(s.place == null ? _settingsText(s, 'Not set', 'تنظیم نشده', 'غير محدد') : '${s.place!.name}${s.place!.country.isEmpty ? '' : ', ${s.place!.country}'}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => push(const PrayerScreen()),
            ),
            SwitchListTile(
              title: Text(_settingsText(s, 'Prayer time reminders', 'یادآوری اوقات نماز', 'تذكيرات أوقات الصلاة')),
              subtitle: Text(s.place == null ? _settingsText(s, 'Choose a city first', 'ابتدا یک شهر انتخاب کنید', 'اختر مدينة أولًا') : _settingsText(s, 'A notification when each prayer begins', 'با شروع هر نماز اعلان دریافت کنید', 'إشعار عند دخول وقت كل صلاة')),
              value: s.notifyPrayers && s.place != null,
              onChanged: s.place == null
                  ? null
                  : (v) async {
                      if (v) {
                        final ok = await PrayerNotifier.requestPermission();
                        if (!ok && context.mounted) showToast(context, _settingsText(s, 'Notifications are turned off for NoorZekr in system settings', 'اعلان‌های نورذکر در تنظیمات سیستم غیرفعال هستند', 'الإشعارات معطّلة لتطبيق نورذكر في إعدادات النظام'));
                      }
                      s.notifyPrayers = v;
                    },
            ),
            SwitchListTile(
              title: Text(_settingsText(s, 'Play the adhan', 'پخش اذان', 'تشغيل الأذان')),
              subtitle: Text(_settingsText(s, 'The call to prayer sounds with each reminder', 'همراه هر یادآوری، صدای اذان پخش می‌شود', 'يُشغّل الأذان مع كل تذكير')),
              value: s.adhan,
              onChanged: (v) => s.adhan = v,
            ),
            if (s.notifyPrayers && s.place != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_settingsText(s, 'Remind me for', 'یادآوری برای', 'ذكّرني عند'), style: TextStyle(color: context.c.textSecondary, fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    for (final k in const ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
                      FilterChip(
                        label: Text(prayerLabel(k, s.languageCode)),
                        selected: s.alertPrayers.contains(k),
                        showCheckmark: false,
                        selectedColor: context.c.accent.withValues(alpha: 0.2),
                        onSelected: (v) => s.setAlert(k, v),
                      ),
                  ]),
                ]),
              ),
            if (s.adhan)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_settingsText(s, 'Adhan sound', 'صدای اذان', 'صوت الأذان'), style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (var i = 0; i < AdhanPlayer.names.length; i++)
                      ChoiceChip(
                        label: Text(_adhanName(s, AdhanPlayer.names[i])),
                        selected: s.adhanSound == i + 1,
                        showCheckmark: false,
                        selectedColor: context.c.accent.withValues(alpha: 0.2),
                        onSelected: (_) {
                          s.adhanSound = i + 1;
                          PrayerNotifier.setSound(i + 1);
                          AdhanPlayer.play(sound: i + 1);
                        },
                      ),
                    ChoiceChip(
                      avatar: const Icon(Icons.folder_open_rounded, size: 18),
                      label: Text(s.adhanSound == 0 && s.adhanFile != null ? _settingsText(s, 'My own', 'صدای دلخواه من', 'صوتي الخاص') : _settingsText(s, 'Choose my own…', 'انتخاب فایل دلخواه…', 'اختر ملفًا خاصًا…')),
                      selected: s.adhanSound == 0,
                      showCheckmark: false,
                      selectedColor: context.c.accent.withValues(alpha: 0.2),
                      onSelected: (_) => _pickOwnAdhan(context, s),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(
                      child: Text(
                        [
                          _settingsText(s, "Madinah: the call to prayer from the Prophet's Mosque, by ejaz215 (CC BY 3.0)", 'مدینه: اذان مسجدالنبی، اثر ejaz215 (CC BY 3.0)', 'المدينة: أذان المسجد النبوي، أداء ejaz215 (CC BY 3.0)'),
                          _settingsText(s, 'Casablanca: the Hassan II Mosque, by Fraguando (CC BY-SA 4.0)', 'کازابلانکا: مسجد حسن دوم، اثر Fraguando (CC BY-SA 4.0)', 'الدار البيضاء: مسجد الحسن الثاني، أداء Fraguando (CC BY-SA 4.0)'),
                          _settingsText(s, 'Ramadan: a mosque call during Ramadan, by daSupremo (CC BY-SA 4.0)', 'رمضان: اذان مسجد در ماه رمضان، اثر daSupremo (CC BY-SA 4.0)', 'رمضان: أذان مسجد خلال شهر رمضان، أداء daSupremo (CC BY-SA 4.0)'),
                          _settingsText(s, 'Calm: "Beautiful adhan" by Adam-synagda (CC0)', 'آرام: «اذان زیبا» اثر Adam-synagda (CC0)', 'هادئ: «أذان جميل» أداء Adam-synagda (CC0)'),
                          _settingsText(s, 'Classic: recorded by Aaqib Azeez (CC BY-SA 4.0)', 'کلاسیک: ضبط‌شده توسط Aaqib Azeez (CC BY-SA 4.0)', 'كلاسيكي: تسجيل Aaqib Azeez (CC BY-SA 4.0)'),
                        ][(s.adhanSound - 1).clamp(0, 4)],
                        style: TextStyle(color: context.c.textSecondary, fontSize: 12.5),
                      ),
                    ),
                    IconButton(onPressed: () => AdhanPlayer.play(sound: s.adhanSound, file: s.adhanFile), tooltip: _settingsText(s, 'Listen', 'پخش', 'استماع'), icon: const Icon(Icons.play_circle_outline_rounded)),
                    IconButton(onPressed: AdhanPlayer.stop, tooltip: _settingsText(s, 'Stop', 'توقف', 'إيقاف'), icon: const Icon(Icons.stop_circle_outlined)),
                  ]),
                ]),
              ),
            ListTile(
              title: Text(_settingsText(s, 'Hijri date adjustment', 'تنظیم تاریخ هجری', 'تعديل التاريخ الهجري')),
              subtitle: Text(s.hijriAdjust == 0 ? _settingsText(s, 'As calculated. Change it by a day if your local moon sighting differs.', 'طبق محاسبه است. اگر رؤیت هلال در منطقه شما متفاوت است، یک روز تغییر دهید.', 'حسب الحساب. غيّره يومًا إذا اختلفت رؤية الهلال في منطقتك.') : '${s.hijriAdjust > 0 ? '+' : ''}${s.hijriAdjust} day${s.hijriAdjust.abs() == 1 ? '' : 's'} from the calculated date'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: s.hijriAdjust <= -2 ? null : () => s.hijriAdjust = s.hijriAdjust - 1, icon: const Icon(Icons.remove_circle_outline_rounded)),
                IconButton(onPressed: s.hijriAdjust >= 2 ? null : () => s.hijriAdjust = s.hijriAdjust + 1, icon: const Icon(Icons.add_circle_outline_rounded)),
              ]),
            ),
            ListTile(
              title: Text(_settingsText(s, 'Verse of the day reminder', 'یادآوری آیه روز', 'تذكير بآية اليوم')),
              subtitle: Text(s.dailyVerseAt < 0 ? _settingsText(s, 'Off', 'خاموش', 'متوقف') : '${(s.dailyVerseAt ~/ 60).toString().padLeft(2, '0')}:${(s.dailyVerseAt % 60).toString().padLeft(2, '0')} ${_settingsText(s, 'every day', 'هر روز', 'يوميًا')}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _pickVerseTime(context),
            ),
            if ((s.notifyPrayers && s.place != null) || s.dailyVerseAt >= 0)
              ListTile(title: Text(_settingsText(s, 'Send a test notification', 'ارسال اعلان آزمایشی', 'إرسال إشعار تجريبي')), trailing: const Icon(Icons.notifications_active_outlined), onTap: () => PrayerNotifier.test(adhan: s.adhan, sound: s.adhanSound, file: s.adhanFile, language: s.languageCode)),
          ]),
        ),
        SliverToBoxAdapter(
          child: group(_settingsText(s, 'Your data', 'اطلاعات شما', 'بياناتك'), [
            ListTile(
              title: Text(_settingsText(s, 'Copy a backup', 'کپی نسخه پشتیبان', 'نسخ نسخة احتياطية')),
              subtitle: Text(_settingsText(s, 'Bookmarks, notes, progress and settings, as text you can keep', 'نشانک‌ها، یادداشت‌ها، پیشرفت و تنظیمات در قالب متنی قابل نگهداری', 'الإشارات المرجعية والملاحظات والتقدم والإعدادات في نص يمكنك الاحتفاظ به')),
              trailing: const Icon(Icons.copy_all_rounded),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: s.exportBackup()));
                if (context.mounted) showToast(context, _settingsText(s, 'Backup copied. Paste it somewhere safe.', 'نسخه پشتیبان کپی شد. آن را در جای امنی نگهداری کنید.', 'تم نسخ النسخة الاحتياطية. احتفظ بها في مكان آمن.'));
              },
            ),
            ListTile(
              title: Text(_settingsText(s, 'Restore from a backup', 'بازیابی از نسخه پشتیبان', 'استعادة نسخة احتياطية')),
              subtitle: Text(_settingsText(s, 'Paste a backup you copied before', 'نسخه پشتیبانی را که قبلاً کپی کرده‌اید جای‌گذاری کنید', 'ألصق نسخة احتياطية نسختها سابقًا')),
              trailing: const Icon(Icons.restore_rounded),
              onTap: () => _restoreDialog(context),
            ),
          ]),
        ),
        SliverToBoxAdapter(
          child: group(_settingsText(s, 'About', 'درباره برنامه', 'حول التطبيق'), [
            ListTile(title: const Text('NoorZekr'), subtitle: Text(_settingsText(s, 'Version ${up.current.isEmpty ? '…' : up.current} · free and open source (MIT)', 'نسخه ${up.current.isEmpty ? '…' : up.current} · رایگان و متن‌باز (MIT)', 'الإصدار ${up.current.isEmpty ? '…' : up.current} · مجاني ومفتوح المصدر (MIT)'))),
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: Text(_settingsText(s, 'Creator and developer', 'سازنده و توسعه‌دهنده', 'المُنشئ والمطوّر')),
              subtitle: const Text('آروین خردمند', textDirection: TextDirection.rtl),
            ),
            ListTile(
              title: Text(up.available ? _settingsText(s, 'Update to ${up.latest}', 'به‌روزرسانی به ${up.latest}', 'التحديث إلى ${up.latest}') : _settingsText(s, 'Check for updates', 'بررسی به‌روزرسانی', 'التحقق من التحديثات')),
              subtitle: Text(up.downloading ? up.statusText(s.languageCode) : up.statusText(s.languageCode)),
              trailing: up.downloading ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, value: up.progress == 0 ? null : up.progress)) : Icon(up.available ? Icons.system_update_alt_rounded : Icons.refresh_rounded),
              onTap: up.checking || up.downloading
                  ? null
                  : () async {
                      if (up.available) {
                        await up.install();
                      } else {
                        await up.check(announce: true);
                      }
                    },
            ),
            ListTile(
              leading: const Icon(Icons.new_releases_outlined),
              title: Text(_settingsText(s, 'What’s new', 'تغییرات نسخه', 'ما الجديد')),
              subtitle: Text(up.latest == null ? _settingsText(s, 'Release notes for the latest version', 'یادداشت تغییرات آخرین نسخه', 'ملاحظات أحدث إصدار') : _settingsText(s, 'Version ${up.latest}', 'نسخه ${up.latest}', 'الإصدار ${up.latest}')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                final notes = up.releaseNotes.trim();
                showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(_settingsText(s, 'What’s new', 'تغییرات نسخه', 'ما الجديد')),
                    content: SizedBox(
                      width: 520,
                      child: SingleChildScrollView(
                        child: SelectableText(
                          notes.isEmpty
                              ? _settingsText(s, 'No release notes were published for this version.', 'برای این نسخه یادداشت تغییراتی منتشر نشده است.', 'لم تُنشر ملاحظات لهذا الإصدار.')
                              : s.languageCode == 'en'
                                  ? notes
                                  : _settingsText(s, 'Release notes are published in English. Open the release page to read the original text.', 'یادداشت‌های انتشار به زبان انگلیسی منتشر شده‌اند. برای مشاهده متن اصلی، صفحه انتشار را باز کنید.', 'ملاحظات الإصدار منشورة باللغة الإنجليزية. افتح صفحة الإصدار لقراءة النص الأصلي.'),
                          style: const TextStyle(height: 1.55),
                        ),
                      ),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(_settingsText(s, 'Close', 'بستن', 'إغلاق'))),
                      if (up.url != null)
                        TextButton(onPressed: () => launchUrl(Uri.parse(up.url!), mode: LaunchMode.externalApplication), child: Text(_settingsText(s, 'Open release page', 'صفحه انتشار', 'فتح صفحة الإصدار'))),
                    ],
                  ),
                );
              },
            ),
            ListTile(title: Text(_settingsText(s, 'Source code and licences', 'کد منبع و مجوزها', 'الشيفرة المصدرية والتراخيص')), subtitle: const Text('github.com/Arvinkheradmand/NoorZekr'), trailing: const Icon(Icons.open_in_new_rounded), onTap: () => launchUrl(Uri.parse('https://github.com/$kRepo'))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Text(
                _settingsText(s, 'Qur’an text and word data: quran.com (Quran Foundation). Recitations: everyayah.com. Translations and tafsir: the open-data sources credited in NOTICE.md. Stories, guides and hadith summaries are written for NoorZekr; please review them with a scholar.', 'متن قرآن و داده‌های واژگانی: quran.com (بنیاد قرآن). تلاوت‌ها: everyayah.com. ترجمه‌ها و تفسیرها از منابع داده‌بازِ درج‌شده در NOTICE.md هستند. داستان‌ها، راهنماها و خلاصه حدیث‌ها برای نورذکر تهیه شده‌اند؛ لطفاً آن‌ها را با عالم دینی بررسی کنید.', 'نص القرآن وبيانات الكلمات: quran.com (مؤسسة القرآن). التلاوات: everyayah.com. الترجمات والتفاسير من مصادر البيانات المفتوحة المذكورة في NOTICE.md. أُعدّت القصص والأدلة وملخصات الأحاديث لنورذكر؛ يُرجى مراجعتها مع عالم.'),
                style: const TextStyle(fontSize: 12.5, height: 1.5),
              ),
            ),
          ]),
        ),
      ],
    );
  }

  void _pickVerseTime(BuildContext context) {
    final s = context.read<AppStore>();
    final options = <(String, int)>[(_settingsText(s, 'Off', 'خاموش', 'متوقف'), -1), ('6:00 AM', 360), ('7:00 AM', 420), ('8:00 AM', 480), ('12:30 PM', 750), ('6:00 PM', 1080), ('9:00 PM', 1260)];
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(_settingsText(s, 'Verse of the day', 'آیه روز', 'آية اليوم')),
        children: [
          for (final o in options)
            SimpleDialogOption(
              onPressed: () async {
                Navigator.pop(ctx);
                if (o.$2 >= 0) await PrayerNotifier.requestPermission();
                s.dailyVerseAt = o.$2;
              },
              child: Row(children: [
                Expanded(child: Text(o.$1, style: const TextStyle(fontSize: 16))),
                if (s.dailyVerseAt == o.$2) Icon(Icons.check_rounded, color: ctx.c.accent),
              ]),
            ),
        ],
      ),
    );
  }

  void _restoreDialog(BuildContext context) {
    final store = context.read<AppStore>();
    final ctl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_settingsText(store, 'Restore a backup', 'بازیابی نسخه پشتیبان', 'استعادة نسخة احتياطية')),
        content: SizedBox(
          width: 420,
          child: TextField(controller: ctl, minLines: 4, maxLines: 8, decoration: InputDecoration(hintText: _settingsText(store, 'Paste the backup text here', 'متن نسخه پشتیبان را اینجا جای‌گذاری کنید', 'ألصق نص النسخة الاحتياطية هنا'))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_settingsText(store, 'Cancel', 'انصراف', 'إلغاء'))),
          FilledButton(
            onPressed: () {
              try {
                final n = store.importBackup(ctl.text.trim());
                Navigator.pop(ctx);
                showToast(context, _settingsText(store, 'Restored $n settings', '$n تنظیم بازیابی شد', 'تمت استعادة $n من الإعدادات'));
              } catch (_) {
                showToast(ctx, _settingsText(store, 'That is not a NoorZekr backup', 'این نسخه پشتیبان نورذکر معتبر نیست', 'هذه ليست نسخة احتياطية صالحة لنورذكر'));
              }
            },
            child: Text(_settingsText(store, 'Restore', 'بازیابی', 'استعادة')),
          ),
        ],
      ),
    );
  }

  void _pickTranslation(BuildContext context) {
    final s = context.read<AppStore>();
    final c = context.c;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Align(
        alignment: Alignment.bottomCenter,
        widthFactor: 1,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          child: Glass(
            blur: 40,
            opacity: 0.96,
            color: c.bg,
            radius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: Column(children: [
              Padding(padding: const EdgeInsets.fromLTRB(22, 20, 22, 8), child: Align(alignment: Alignment.centerLeft, child: Text(_settingsText(s, 'Translation', 'ترجمه', 'الترجمة'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)))),
              Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 8), child: Align(alignment: Alignment.centerLeft, child: Text(_settingsText(s, 'Other languages download once, then work offline.', 'زبان‌های دیگر یک‌بار دریافت می‌شوند و سپس بدون اینترنت در دسترس هستند.', 'تُنزّل اللغات الأخرى مرة واحدة ثم تعمل دون اتصال بالإنترنت.'), style: TextStyle(color: c.textSecondary, fontSize: 13)))),
              Expanded(
                child: ListView(children: [
                  for (final t in Quran.I.translations)
                    ListTile(
                      title: Text(localizedTranslationNameFor(s.languageCode, t)),
                      subtitle: Text(localizedLanguageNameFor(s.languageCode, t.lang)),
                      trailing: t.id == s.translationId ? Icon(Icons.check_rounded, color: c.accent) : null,
                      onTap: () {
                        s.translationId = t.id;
                        Navigator.of(ctx).pop();
                      },
                    ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _pickReciter(BuildContext context) {
    final s = context.read<AppStore>();
    final c = context.c;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Align(
        alignment: Alignment.bottomCenter,
        widthFactor: 1,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.of(ctx).size.height * 0.75),
          child: Glass(
            blur: 40,
            opacity: 0.96,
            color: c.bg,
            radius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: ListView(children: [
              for (final r in kReciters)
                ListTile(
                  title: Text(localizedReciterNameFor(s.languageCode, r.$1)),
                  trailing: r.$1 == s.reciter ? Icon(Icons.check_rounded, color: c.accent) : null,
                  onTap: () {
                    s.reciter = r.$1;
                    Navigator.of(ctx).pop();
                    final au = context.read<AudioController>();
                    final now = au.current;
                    if (now != null && au.playing) au.playVerse(now.s, now.a); // carry on in the new voice
                  },
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({required this.id, required this.name, required this.colors, required this.selected, required this.onTap});
  final String id, name;
  final IqraColors colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return GestureDetector(
      onTap: () => selected ? onTap() : ThemeWave.run(context, onTap),
      child: Column(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 72,
          height: 54,
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? c.accent : c.separator, width: selected ? 2.5 : 1),
          ),
          child: Stack(children: [
            Positioned(left: 8, top: 8, right: 22, child: Container(height: 5, decoration: BoxDecoration(color: colors.text, borderRadius: BorderRadius.circular(3)))),
            Positioned(left: 8, top: 19, right: 38, child: Container(height: 4, decoration: BoxDecoration(color: colors.textSecondary, borderRadius: BorderRadius.circular(3)))),
            Positioned(left: 8, bottom: 8, child: Container(width: 22, height: 10, decoration: BoxDecoration(color: colors.accent, borderRadius: BorderRadius.circular(5)))),
          ]),
        ),
        const SizedBox(height: 5),
        Text(name, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w800 : FontWeight.w500)),
      ]),
    );
  }
}


/// Android: shows whether the lock-screen / notification controls can appear, and fixes the usual reasons with one tap.
/// Lets the person use any audio file from the device as the adhan (copied into the app, so it keeps working).
Future<void> _pickOwnAdhan(BuildContext context, AppStore s) async {
  try {
    final file = await openFile(acceptedTypeGroups: const [XTypeGroup(label: 'Audio', extensions: ['mp3', 'ogg', 'm4a', 'wav', 'aac', 'opus', 'flac'])]);
    if (file == null) return;
    final dir = await getApplicationSupportDirectory();
    final ext = file.name.contains('.') ? file.name.split('.').last.toLowerCase() : 'mp3';
    final dest = File('${dir.path}${Platform.pathSeparator}adhan_own.$ext');
    await dest.writeAsBytes(await file.readAsBytes(), flush: true);
    s.adhanFile = dest.path;
    s.adhanSound = 0;
    PrayerNotifier.setSound(0, path: dest.path);
    AdhanPlayer.play(sound: 0, file: dest.path);
  } catch (e) {
    if (context.mounted) showToast(context, _settingsText(s, 'Could not use that file ($e)', 'استفاده از این فایل ممکن نشد ($e)', 'تعذّر استخدام هذا الملف ($e)'));
  }
}

class _PhoneControlsTile extends StatefulWidget {
  const _PhoneControlsTile();

  @override
  State<_PhoneControlsTile> createState() => _PhoneControlsTileState();
}

class _PhoneControlsTileState extends State<_PhoneControlsTile> with WidgetsBindingObserver {
  bool? _allowed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check(); // back from the system settings page
  }

  Future<void> _check() async {
    final on = await PhoneSetup.notificationsOn();
    if (mounted) setState(() => _allowed = on);
  }

  Future<void> _fix() async {
    if (_allowed == false) {
      await PrayerNotifier.requestPermission();
      await _check();
      if (_allowed == false) await PhoneSetup.openNotificationSettings(); // the system will not ask again: open its page
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      ValueListenableBuilder<String>(
        valueListenable: IqraMediaSession.status,
        builder: (_, st, __) {
          final off = _allowed == false;
          final failed = st.startsWith('Could not');
          final store = context.read<AppStore>();
          return ListTile(
            leading: Icon(off || failed ? Icons.notifications_off_rounded : Icons.lock_clock_rounded, color: off || failed ? Colors.orange : c.accent),
            title: Text(_settingsText(context.read<AppStore>(), 'Lock-screen and notification controls', 'کنترل‌های صفحه قفل و اعلان‌ها', 'عناصر التحكم في شاشة القفل والإشعارات')),
            subtitle: Text(
              failed
                  ? _settingsText(store, 'Media controls are temporarily unavailable.', 'کنترل‌های رسانه موقتاً در دسترس نیستند.', 'عناصر التحكم بالوسائط غير متاحة مؤقتًا.')
                  : off
                      ? _settingsText(store, 'Notifications are off for NoorZekr, so the controls cannot show. Tap to turn them on.', 'اعلان‌های نورذکر خاموش هستند و کنترل‌ها نمایش داده نمی‌شوند. برای فعال‌کردن، لمس کنید.', 'إشعارات نورذكر متوقفة، لذلك لا تظهر عناصر التحكم. اضغط لتفعيلها.')
                      : _settingsText(store, 'On: while a recitation plays you can pause, skip and bookmark from the lock screen and the notification.', 'فعال: هنگام پخش تلاوت می‌توانید از صفحه قفل یا اعلان، پخش را متوقف کنید، جلو بروید یا نشانه‌گذاری کنید.', 'مفعّلة: أثناء التلاوة يمكنك الإيقاف المؤقت أو التخطي أو وضع إشارة مرجعية من شاشة القفل أو الإشعار.'),
            ),
            trailing: off ? const Icon(Icons.chevron_right_rounded) : null,
            onTap: off ? _fix : null,
          );
        },
      ),
      ListTile(
        leading: Icon(Icons.battery_saver_rounded, color: c.accent),
        title: Text(_settingsText(context.read<AppStore>(), 'Keep playing in the background', 'ادامه پخش در پس‌زمینه', 'متابعة التشغيل في الخلفية')),
        subtitle: Text(_settingsText(context.read<AppStore>(), 'If your phone stops the recitation, or misses the adhan, when the screen is off: open this page and set NoorZekr to Unrestricted (or Do not optimise).', 'اگر با خاموش شدن صفحه، پخش تلاوت متوقف می‌شود یا اذان پخش نمی‌شود، در تنظیمات باتری این برنامه را روی «بدون محدودیت» یا «بهینه‌سازی نشود» قرار دهید.', 'إذا توقف الهاتف عن التلاوة أو فاتك الأذان عند إطفاء الشاشة، فافتح هذه الصفحة واضبط نورذكر على «بلا قيود» أو «عدم التحسين».')),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: PhoneSetup.openBatterySettings,
      ),
    ]);
  }
}
