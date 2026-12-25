import 'package:flutter/widgets.dart';

import 'package:provider/provider.dart';

import '../core/store.dart';

/// Small shared UI translation helper for app-owned interface copy.
/// Quran translations remain data-driven and are handled by TranslationModel.
String uiText(BuildContext context, String en, String fa, String ar) {
  final language = context.watch<AppStore>().languageCode;
  return switch (language) {
    'fa' => fa,
    'ar' => ar,
    _ => en,
  };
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

Map<String, dynamic>? localizedExplanation(
  BuildContext context,
  Map<String, dynamic> data,
) {
  final language = Localizations.localeOf(context).languageCode;
  final key = language == 'fa' ? 'faX' : language == 'ar' ? 'arX' : 'x';
  final value = data[key];
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.cast<String, dynamic>();
  return null;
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
