import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/content.dart';
import '../l10n.dart';
import '../../core/quran.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/translation.dart';
import '../widgets.dart';
import '../reader.dart';
import '../share_card.dart';
import 'hadith_detail.dart';
import 'story_screen.dart';

int _seedOf(String s) => s.codeUnits.fold<int>(7, (a, b) => (a * 31 + b) & 0xFFFF);

/// A story as a coloured cover with its Arabic title: used in shelves.
class StoryTile extends StatelessWidget {
  const StoryTile({super.key, required this.story, this.width = 170, this.height});
  final J story;
  final double width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final id = story['id'] as String;
    final mins = Content.I.readingMinutes(story);
    final title = localizedStoryTitle(context, story);
    return Pressable(
      onTap: () => openStory(context, id),
      radius: 20,
      scale: 0.97,
      hover: false,
      child: SizedBox(
        width: width,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ColorTile(
            seed: _seedOf(id),
            width: width,
            height: height ?? width * 0.98,
            radius: 18,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(uiText(context, '$mins min', '$mins دقیقه', '$mins دقيقة'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5, fontWeight: FontWeight.w700)),
                const Spacer(),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: SizedBox(
                    width: double.infinity,
                    child: FittedBox(
                      alignment: Alignment.centerRight,
                      fit: BoxFit.scaleDown,
                      child: Text((story['ar'] as String?) ?? '', style: const TextStyle(fontFamily: kArabicFont, color: Colors.white, fontSize: 26, height: 1.3)),
                    ),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.25)),
        ]),
      ),
    );
  }
}

/// A wider list row for a story, with the first lines of the text.
class StoryRow extends StatelessWidget {
  const StoryRow({super.key, required this.story, this.index});
  final J story;
  final int? index;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final id = story['id'] as String;
    final first = localizedStoryParagraph(context, story, 0).replaceAll(RegExp(r'\s+'), ' ');
    final title = localizedStoryTitle(context, story);
    final language = context.watch<AppStore>().languageCode;
    final mins = Content.I.readingMinutes(story);
    final era = story['era'] as String?;
    return Pressable(
      onTap: () => openStory(context, id),
      radius: 16,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ColorTile(
            seed: _seedOf(id),
            width: 64,
            height: 64,
            radius: 14,
            child: Center(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text((story['ar'] as String?) ?? '', style: const TextStyle(fontFamily: kArabicFont, color: Colors.white, fontSize: 19))),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${index != null ? '$index. ' : ''}$title', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.25)),
              const SizedBox(height: 2),
              Text(language == 'en' ? '${era != null ? '$era · ' : ''}$mins min read' : uiText(context, '$mins min read', '$mins دقیقه مطالعه', '$mins دقیقه قراءة'), style: TextStyle(color: c.accent, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(first, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textSecondary, fontSize: 13.5, height: 1.35)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class HadithCard extends StatelessWidget {
  const HadithCard({super.key, required this.h});
  final Map<String, dynamic> h;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final store = context.watch<AppStore>();
    final key = 'hadith:${h['id']}';
    final language = store.languageCode;
    final title = localizedField(context, h, 'title');
    final summary = localizedField(context, h, 'en');
    final source = localizedField(context, h, 'src');
    final text = [h['ar'], if (summary.isNotEmpty) summary, if (source.isNotEmpty) '— $source'].join('\n\n');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
        const SizedBox(height: 12),
        Directionality(textDirection: TextDirection.rtl, child: Text(h['ar'] as String, style: TextStyle(fontFamily: kArabicFont, fontSize: 26, height: 1.9, color: c.text))),
        if (summary.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(uiText(context, 'TRANSLATION', 'ترجمه', 'الترجمة'), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: c.accent)),
          const SizedBox(height: 4),
          Text(summary, style: TextStyle(fontSize: 15.5, height: 1.5, color: c.text)),
        ],
        if (source.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(source, style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
        ],
        const SizedBox(height: 6),
        if (h['x'] != null && language == 'en')
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: FilledButton.tonalIcon(
              onPressed: () => openHadith(context, h),
              icon: const Icon(Icons.auto_stories_rounded, size: 18),
              label: Text(uiText(context, 'Read the explanation', 'خواندن شرح', 'قراءة الشرح')),
            ),
          ),
        Wrap(children: [
          _ActBtn(store.isFav(key) ? Icons.favorite_rounded : Icons.favorite_border_rounded, store.isFav(key) ? uiText(context, 'Saved', 'ذخیره‌شده', 'محفوظ') : uiText(context, 'Save', 'ذخیره', 'حفظ'), () => store.toggleFav(key), on: store.isFav(key)),
          _ActBtn(Icons.copy_rounded, uiText(context, 'Copy', 'کپی', 'نسخ'), () {
            Clipboard.setData(ClipboardData(text: text));
            showToast(context, uiText(context, 'Copied', 'کپی شد', 'تم النسخ'));
          }),
          _ActBtn(Icons.image_rounded, uiText(context, 'Image', 'تصویر', 'صورة'), () => showShareCard(context, arabic: h['ar'] as String, translation: summary, reference: source)),
          _ActBtn(Icons.ios_share_rounded, uiText(context, 'Share', 'اشتراک‌گذاری', 'مشاركة'), () => SharePlus.instance.share(ShareParams(text: text))),
        ]),
      ]),
    );
  }
}

class _ActBtn extends StatelessWidget {
  const _ActBtn(this.icon, this.label, this.onTap, {this.on = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      radius: 10,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(children: [
          Icon(icon, size: 19, color: on ? c.accent : c.textSecondary),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: on ? c.accent : c.textSecondary)),
        ]),
      ),
    );
  }
}

/// A verse or range from the Qur'an with its translation, tap to open in the reader.
class VerseBlock extends StatelessWidget {
  const VerseBlock({super.key, required this.s, required this.a, this.b});
  final int s, a;
  final int? b;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final tr = context.watch<TranslationModel>();
    final last = (b ?? a).clamp(a, Quran.I.surah(s).ayahs.length);
    final ayahs = [for (var i = a; i <= last; i++) Quran.I.ayah(s, i)];
    return Pressable(
      onTap: () => openReader(context, surah: s, ayah: a),
      radius: 18,
      scale: 0.99,
      hover: false,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(ayahs.map((x) => x.ar).join(' '), style: TextStyle(fontFamily: kArabicFont, fontSize: 27, height: 1.9, color: c.text)),
          ),
          const SizedBox(height: 8),
          Text(ayahs.map(tr.text).join(' '), style: TextStyle(fontSize: 15.5, height: 1.5, color: c.textSecondary)),
          const SizedBox(height: 8),
          Text('${uiText(context, Quran.I.surah(s).en, Quran.I.surah(s).ar, Quran.I.surah(s).ar)} ${last == a ? '$s:$a' : '$s:$a–$last'}', style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 13.5)),
        ]),
      ),
    );
  }
}

/// A dua or dhikr with an optional repeat counter.
class DuaBlock extends StatefulWidget {
  const DuaBlock({super.key, required this.ar, this.en, this.fa, this.arTranslation, this.tl, this.count = 1, this.note, this.faNote, this.arNote, this.source, this.faSource, this.arSource, this.favKey});
  final String ar;
  final String? en, fa, arTranslation, tl, note, faNote, arNote, source, faSource, arSource, favKey;
  final int count;

  @override
  State<DuaBlock> createState() => _DuaBlockState();
}

class _DuaBlockState extends State<DuaBlock> {
  int _done = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final store = context.watch<AppStore>();
    final fin = _done >= widget.count;
    final translation = store.languageCode == 'en' ? widget.en : store.languageCode == 'fa' ? widget.fa : widget.arTranslation;
    final note = store.languageCode == 'en' ? widget.note : store.languageCode == 'fa' ? widget.faNote : widget.arNote;
    final source = store.languageCode == 'en' ? widget.source : store.languageCode == 'fa' ? widget.faSource : widget.arSource;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: fin ? c.accent.withValues(alpha: 0.12) : c.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Directionality(textDirection: TextDirection.rtl, child: Text(widget.ar, textAlign: TextAlign.start, style: TextStyle(fontFamily: kArabicFont, fontSize: 25, height: 2.05, color: c.text))),
        if (store.languageCode == 'en' && widget.tl != null && widget.tl!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(widget.tl!, style: TextStyle(color: c.accent, fontStyle: FontStyle.italic, height: 1.4, fontSize: 14.5)),
        ],
        if (translation != null && translation.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(translation, textAlign: TextAlign.start, style: TextStyle(fontSize: 15.5, height: 1.7, color: c.text)),
        ],
        if (note != null && note.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
            decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(12)),
            child: Text(note, textAlign: TextAlign.start, style: TextStyle(color: c.textSecondary, fontSize: 13.5, height: 1.65)),
          ),
        ],
        if (source != null && source.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(source, style: TextStyle(color: c.textSecondary, fontSize: 12, height: 1.4)),
        ],
        const SizedBox(height: 12),
        Row(children: [
          if (widget.count > 1)
            Pressable(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() => _done = fin ? 0 : _done + 1);
              },
              radius: 100,
              scale: 0.93,
              hover: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: fin ? c.accent : c.bg, borderRadius: BorderRadius.circular(100), border: Border.all(color: c.accent)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(fin ? Icons.check_rounded : Icons.repeat_rounded, size: 18, color: fin ? c.onAccent : c.accent),
                  const SizedBox(width: 8),
                  Text(fin ? uiText(context, 'Done · tap to reset', 'انجام شد · برای شروع دوباره بزن', 'تم · اضغط لإعادة الضبط') : '$_done / ${widget.count}', style: TextStyle(fontWeight: FontWeight.w700, color: fin ? c.onAccent : c.accent)),
                ]),
              ),
            ),
          const Spacer(),
          if (widget.favKey != null) _ActBtn(store.isFav(widget.favKey!) ? Icons.favorite_rounded : Icons.favorite_border_rounded, '', () => store.toggleFav(widget.favKey!), on: store.isFav(widget.favKey!)),
          _ActBtn(Icons.copy_rounded, '', () {
            final translation = store.languageCode == 'en' ? widget.en : store.languageCode == 'fa' ? widget.fa : widget.arTranslation;
            Clipboard.setData(ClipboardData(text: '${widget.ar}\n\n${translation ?? ''}'));
            showToast(context, uiText(context, 'Copied', 'کپی شد', 'تم النسخ'));
          }),
        ]),
      ]),
    );
  }
}


void openHadith(BuildContext context, Map<String, dynamic> h) {
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => HadithDetailScreen(
      title: localizedField(context, h, 'title'),
      arabic: h['ar'] as String,
      summary: localizedField(context, h, 'en'),
      source: localizedField(context, h, 'src'),
      explain: context.read<AppStore>().languageCode == 'en' ? (h['x'] as Map?)?.cast<String, dynamic>() : null,
      favKey: 'hadith:${h['id']}',
    ),
  ));
}
