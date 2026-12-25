import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/quran.dart';
import '../core/store.dart';
import '../core/translation.dart';
import '../core/theme.dart';
import 'widgets.dart';

/// Shows Arabic word segments. English mode adds glosses; Persian mode shows the selected verse translation.
class WordGrid extends StatelessWidget {
  const WordGrid({super.key, required this.ayah, required this.fontSize});
  final Ayah ayah;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final language = context.watch<AppStore>().languageCode;
    final translation = context.watch<TranslationModel>();
    final verseTranslation = language == 'fa' && translation.info.lang == 'fa' ? translation.text(ayah) : '';
    return FutureBuilder<List<WbwWord>>(
      future: Quran.I.wordsOf(ayah.surah, ayah.n),
      builder: (context, snap) {
        if (!snap.hasData) return SizedBox(height: fontSize * 2.4);
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 12,
                children: [
                  for (final w in snap.data!)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 44, maxWidth: 120),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(w.ar, textAlign: TextAlign.center, style: TextStyle(fontFamily: kArabicFont, fontSize: fontSize * 0.9, height: 1.6, color: c.text)),
                        if (language == 'en') Directionality(
                          textDirection: TextDirection.ltr,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(w.translit, textAlign: TextAlign.center, style: TextStyle(color: c.accent, fontSize: 11.5, fontWeight: FontWeight.w600)),
                            Text(w.meaning, textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary, fontSize: 11.5, height: 1.25)),
                          ]),
                        ),
                      ]),
                    ),
                ],
              ),
              if (verseTranslation.isNotEmpty) Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(verseTranslation, textAlign: TextAlign.start, style: TextStyle(color: c.textSecondary, fontSize: 14.5, height: 1.65)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The verse's transliteration as one line of text.
class Transliteration extends StatelessWidget {
  const Transliteration({super.key, required this.ayah, this.size = 14.5});
  final Ayah ayah;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (context.watch<AppStore>().languageCode != 'en') return const SizedBox.shrink();
    return FutureBuilder<List<WbwWord>>(
      future: Quran.I.wordsOf(ayah.surah, ayah.n),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(snap.data!.map((w) => w.translit).join(' '), style: TextStyle(color: c.accent, fontStyle: FontStyle.italic, fontSize: size, height: 1.5)),
        );
      },
    );
  }
}
