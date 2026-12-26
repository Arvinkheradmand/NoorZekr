import 'package:flutter/widgets.dart';

import 'package:provider/provider.dart';

import '../core/quran.dart';
import '../core/store.dart';
import '../core/theme.dart';

/// Small shared UI translation helper for app-owned interface copy.
/// Quran translations remain data-driven and are handled by TranslationModel.
String uiTextFor(String language, String en, String fa, String ar) {
  return switch (language) {
    'fa' => fa,
    'ar' => ar,
    _ => en,
  };
}

/// Build-time copy uses [uiText]; callbacks and async handlers use [uiTextFor] with a non-listening read.
String uiText(BuildContext context, String en, String fa, String ar) =>
    uiTextFor(context.watch<AppStore>().languageCode, en, fa, ar);

String localizedLanguageNameFor(String languageCode, String code) {
  final language = code.split(RegExp(r'[_-]')).first.toLowerCase();
  const en = {'en': 'English', 'fa': 'Persian', 'ar': 'Arabic'};
  const fa = {'en': 'انگلیسی', 'fa': 'فارسی', 'ar': 'عربی'};
  const ar = {'en': 'الإنجليزية', 'fa': 'الفارسية', 'ar': 'العربية'};
  return uiTextFor(languageCode, en[language] ?? code.toUpperCase(), fa[language] ?? code.toUpperCase(), ar[language] ?? code.toUpperCase());
}

String localizedLanguageName(BuildContext context, String code) =>
    localizedLanguageNameFor(context.watch<AppStore>().languageCode, code);

String localizedThemeName(BuildContext context, ThemeDef theme) {
  const fa = {
    'Light': 'روشن', 'Sepia': 'سپیا', 'Rose': 'رز', 'Ocean': 'اقیانوس',
    'Lavender': 'اسطوخودوس', 'Dark': 'تاریک', 'Midnight': 'نیمه‌شب',
    'Forest': 'جنگل', 'Dune': 'تپه شنی', 'Sage': 'مریم‌گلی',
    'Amethyst': 'آمتیست', 'Ember': 'اخگر', 'Black': 'سیاه',
  };
  const ar = {
    'Light': 'فاتح', 'Sepia': 'بني معتّق', 'Rose': 'وردي', 'Ocean': 'المحيط',
    'Lavender': 'الخزامى', 'Dark': 'داكن', 'Midnight': 'منتصف الليل',
    'Forest': 'الغابة', 'Dune': 'الكثبان', 'Sage': 'الميرمية',
    'Amethyst': 'الجمشت', 'Ember': 'الجمر', 'Black': 'أسود',
  };
  return uiText(context, theme.name, fa[theme.name] ?? theme.name, ar[theme.name] ?? theme.name);
}

String localizedStoryTitle(BuildContext context, Map<String, dynamic> story) {
  final language = context.watch<AppStore>().languageCode;
  if (language == 'fa') return (story['faTitle'] ?? story['arTitle'] ?? story['ar'] ?? story['title']).toString();
  if (language == 'ar') return (story['arTitle'] ?? story['ar'] ?? story['title']).toString();
  return (story['title'] ?? '').toString();
}

String localizedStoryParagraph(BuildContext context, Map<String, dynamic> story, int index) {
  final language = context.watch<AppStore>().languageCode;
  final key = language == 'fa' ? 'faP' : language == 'ar' ? 'arP' : 'p';
  final paragraphs = (story[key] as List?) ?? (story['p'] as List? ?? const []);
  if (index < 0 || index >= paragraphs.length) return '';
  return paragraphs[index].toString();
}

String localizedShelfTitle(BuildContext context, Map<String, dynamic> shelf) {
  final language = context.watch<AppStore>().languageCode;
  final id = shelf['id']?.toString() ?? '';
  const fa = {
    'prophets': 'داستان پیامبران', 'quran': 'داستان‌های قرآن', 'sira': 'زندگی پیامبر',
    'companions': 'یاران پیامبر', 'situations': 'موقعیت‌های نبوی', 'told': 'روایت‌های پیامبر',
    'women': 'زنان مؤمن', 'scholars': 'عالمان و دانش‌پژوهان', 'history': 'رویدادهای تاریخ اسلام',
  };
  const ar = {
    'prophets': 'قصص الأنبياء', 'quran': 'قصص القرآن', 'sira': 'السيرة النبوية',
    'companions': 'الصحابة', 'situations': 'مواقف نبوية', 'told': 'قصص رواها النبي ﷺ',
    'women': 'نساء مؤمنات', 'scholars': 'العلماء وطلاب العلم', 'history': 'محطات من التاريخ الإسلامي',
  };
  if (language == 'fa') return fa[id] ?? (shelf['faTitle'] ?? shelf['ar'] ?? shelf['title'] ?? '').toString();
  if (language == 'ar') return ar[id] ?? (shelf['arTitle'] ?? shelf['ar'] ?? shelf['title'] ?? '').toString();
  return (shelf['title'] ?? '').toString();
}

String localizedShelfBlurb(BuildContext context, Map<String, dynamic> shelf) {
  final language = context.watch<AppStore>().languageCode;
  final id = shelf['id']?.toString() ?? '';
  const fa = {
    'prophets': 'سرگذشت پیامبرانی که خداوند در قرآن از آنان یاد کرده است.',
    'quran': 'مردمان، مکان‌ها و رویدادهایی که قرآن از آن‌ها سخن می‌گوید.',
    'sira': 'زندگی پیامبر اسلام ﷺ از آغاز دعوت تا پایان عمر.',
    'companions': 'زندگی و ویژگی‌های یاران پیامبر ﷺ.',
    'situations': 'درس‌هایی از موقعیت‌ها و رفتارهای پیامبر ﷺ.',
    'told': 'روایت‌هایی که پیامبر ﷺ برای یارانش بیان کرده است.',
    'women': 'زندگی زنان مؤمن و نقش آنان در تاریخ اسلام.',
    'scholars': 'زندگی عالمان و تلاش آنان در راه دانش.',
    'history': 'رویدادهای مهم و اثرگذار در تاریخ اسلام.',
  };
  const ar = {
    'prophets': 'قصص الأنبياء الذين ذكرهم الله في القرآن.',
    'quran': 'أشخاص وأماكن وأحداث تحدث عنها القرآن.',
    'sira': 'سيرة النبي ﷺ من بداية الدعوة إلى وفاته.',
    'companions': 'حياة أصحاب النبي ﷺ وصفاتهم.',
    'situations': 'دروس من مواقف النبي ﷺ وأخلاقه.',
    'told': 'قصص رواها النبي ﷺ لأصحابه.',
    'women': 'سير نساء مؤمنات وأدوارهن في التاريخ الإسلامي.',
    'scholars': 'حياة العلماء وجهودهم في طلب العلم.',
    'history': 'أحداث مهمة ومؤثرة في التاريخ الإسلامي.',
  };
  if (language == 'fa') return fa[id] ?? (shelf['faBlurb'] ?? shelf['blurb'] ?? '').toString();
  if (language == 'ar') return ar[id] ?? (shelf['arBlurb'] ?? shelf['blurb'] ?? '').toString();
  return (shelf['blurb'] ?? '').toString();
}

String localizedField(BuildContext context, Map<String, dynamic> data, String field) {
  final language = context.watch<AppStore>().languageCode;
  if (field.isEmpty) return '';
  final suffix = '${field[0].toUpperCase()}${field.substring(1)}';
  final key = language == 'fa' ? 'fa$suffix' : language == 'ar' ? 'ar$suffix' : field;
  return (language == 'en' ? data[field] : data[key] ?? '').toString();
}

List<String> localizedListField(BuildContext context, Map<String, dynamic> data, String field) {
  final language = context.watch<AppStore>().languageCode;
  final suffix = field.isEmpty ? '' : '${field[0].toUpperCase()}${field.substring(1)}';
  final key = language == 'fa' ? 'fa$suffix' : language == 'ar' ? 'ar$suffix' : field;
  final value = language == 'en' ? data[field] : data[key];
  return value is List ? value.map((item) => item.toString()).toList() : const <String>[];
}

/// Display reciter names in the selected interface script without changing their identity.
String localizedReciterNameFor(String language, String id) {
  if (language == 'en') return reciterName(id);
  const fa = {
    'Alafasy_128kbps': 'مشاری العفاسی',
    'Abdul_Basit_Murattal_192kbps': 'عبدالباسط عبدالصمد (مرتل)',
    'Abdul_Basit_Mujawwad_128kbps': 'عبدالباسط عبدالصمد (مجود)',
    'Husary_128kbps': 'محمود خلیل الحصری',
    'Husary_Muallim_128kbps': 'حصری (آموزشی، همراه با تکرار)',
    'Minshawy_Murattal_128kbps': 'محمد صدیق منشاوی (مرتل)',
    'Minshawy_Mujawwad_192kbps': 'محمد صدیق منشاوی (مجود)',
    'Abdurrahmaan_As-Sudais_192kbps': 'عبدالرحمن السدیس',
    'Saood_ash-Shuraym_128kbps': 'سعود الشریم',
    'Maher_AlMuaiqly_64kbps': 'ماهر المعیقلی',
    'Abdullah_Basfar_192kbps': 'عبدالله بصفر',
    'Hudhaify_128kbps': 'علی حذیفی',
    'Muhammad_Ayyoub_128kbps': 'محمد ایوب',
    'Muhammad_Jibreel_128kbps': 'محمد جبریل',
    'Ghamadi_40kbps': 'سعد الغامدی',
    'Abu_Bakr_Ash-Shaatree_128kbps': 'ابوبکر شاطری',
    'Hani_Rifai_192kbps': 'هانی رفاعی',
    'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net': 'احمد عجمی',
    'Yasser_Ad-Dussary_128kbps': 'یاسر الدوسری',
    'Nasser_Alqatami_128kbps': 'ناصر القطامی',
    'Salah_Al_Budair_128kbps': 'صلاح البدیر',
  };
  const ar = {
    'Alafasy_128kbps': 'مشاري العفاسي',
    'Abdul_Basit_Murattal_192kbps': 'عبد الباسط عبد الصمد (مرتل)',
    'Abdul_Basit_Mujawwad_128kbps': 'عبد الباسط عبد الصمد (مجود)',
    'Husary_128kbps': 'محمود خليل الحصري',
    'Husary_Muallim_128kbps': 'الحصري (تعليمي مع التكرار)',
    'Minshawy_Murattal_128kbps': 'محمد صديق المنشاوي (مرتل)',
    'Minshawy_Mujawwad_192kbps': 'محمد صديق المنشاوي (مجود)',
    'Abdurrahmaan_As-Sudais_192kbps': 'عبد الرحمن السديس',
    'Saood_ash-Shuraym_128kbps': 'سعود الشريم',
    'Maher_AlMuaiqly_64kbps': 'ماهر المعيقلي',
    'Abdullah_Basfar_192kbps': 'عبد الله بصفر',
    'Hudhaify_128kbps': 'علي الحذيفي',
    'Muhammad_Ayyoub_128kbps': 'محمد أيوب',
    'Muhammad_Jibreel_128kbps': 'محمد جبريل',
    'Ghamadi_40kbps': 'سعد الغامدي',
    'Abu_Bakr_Ash-Shaatree_128kbps': 'أبو بكر الشاطري',
    'Hani_Rifai_192kbps': 'هاني الرفاعي',
    'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net': 'أحمد العجمي',
    'Yasser_Ad-Dussary_128kbps': 'ياسر الدوسري',
    'Nasser_Alqatami_128kbps': 'ناصر القطامي',
    'Salah_Al_Budair_128kbps': 'صلاح البدير',
  };
  return (language == 'fa' ? fa : ar)[id] ?? reciterName(id);
}

String localizedReciterName(BuildContext context, String id) =>
    localizedReciterNameFor(context.watch<AppStore>().languageCode, id);

/// Localize translator attributions while preserving source identifiers.
String localizedTranslationNameFor(String language, PackInfo translation) {
  if (language == 'en') return translation.name;
  const fa = {
    'en.sahih': 'صحیح اینترنشنال', 'en.yusufali': 'عبدالله یوسف‌علی',
    'en.pickthall': 'محمد مارمادوکه ویلیام پیکتال', 'en.asad': 'محمد اسد',
    'en.itani': 'قرآن روشن، ترجمه طلال ایتانی',
    'en.hilali': 'محمد تقی‌الدین هلالی و محمد محسن خان',
    'en.arberry': 'آرتور جان آربری', 'en.shakir': 'محمد حبیب شاکر',
    'en.maududi': 'ابوالاعلی مودودی', 'en.qarai': 'علی‌قلی قرائی',
    'en.wahiduddin': 'وحیدالدین خان', 'en.mubarakpuri': 'مبارکپوری',
    'fa.makarem': 'ناصر مکارم شیرازی', 'fa.ayati': 'عبدالمحمد آیتی',
    'fa.ghomshei': 'مهدی الهی قمشه‌ای',
  };
  const ar = {
    'en.sahih': 'صحيح إنترناشيونال', 'en.yusufali': 'عبد الله يوسف علي',
    'en.pickthall': 'محمد مارمادوك ويليام بيكتال', 'en.asad': 'محمد أسد',
    'en.itani': 'القرآن الواضح، ترجمة طلال إيتاني',
    'en.hilali': 'محمد تقي الدين الهلالي ومحمد محسن خان',
    'en.arberry': 'آرثر جون آربري', 'en.shakir': 'محمد حبيب شاكر',
    'en.maududi': 'أبو الأعلى المودودي', 'en.qarai': 'علي قلي قرائي',
    'en.wahiduddin': 'وحيد الدين خان', 'en.mubarakpuri': 'مباركبوري',
    'fa.makarem': 'ناصر مكارم الشيرازي', 'fa.ayati': 'عبد المحمد آيتي',
    'fa.ghomshei': 'مهدي إلهي قمشه إي',
  };
  return (language == 'fa' ? fa : ar)[translation.id] ?? translation.name;
}

String localizedTranslationName(BuildContext context, PackInfo translation) =>
    localizedTranslationNameFor(context.watch<AppStore>().languageCode, translation);
