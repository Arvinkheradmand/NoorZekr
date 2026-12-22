# NoorZekr: IQRA-based integration

## Decision and upstream

The Android application is being migrated from the earlier native Kotlin/Jetpack Compose prototype to a Flutter application based on **IQRA**.

- Upstream project: https://github.com/SamaOmmy/IQRA
- Upstream license: MIT (application source code only)
- Upstream author: Sama Ommy
- Upstream baseline inspected: main, tree 4cc11f4d9befab7cde694dfb7e9b44f96257ca34
- NoorZekr product owner and downstream maintainer: Arvin Kheradmand

The upstream project already provides a 604-page Madani Mushaf with 15 lines per page, responsive two-page layout, recitation playback, reciter selection, audio downloads/cache, translations, tafsir, bookmarks, search, adhkar, hadith, prayer tools, and offline data.

## Integration policy

1. Preserve upstream copyright notices and the complete upstream MIT license.
2. Keep upstream attribution visible in the app's About/Credits screen and in this repository.
3. Clearly identify NoorZekr-specific modifications; do not imply that upstream code was originally authored by NoorZekr.
4. Treat Quran text, translations, tafsir, fonts, recitation recordings, and adhan recordings as separately licensed works. Their source-specific terms in IQRA-NOTICE.md must be retained and checked before redistributing each asset.
5. Do not bundle optional King Fahd Complex Mushaf fonts or glyph files in public builds unless the specific Quran Foundation terms are met. The upstream project explicitly keeps those assets out of its public repository/build.
6. Keep the earlier Kotlin prototype history intact. The migration is developed on integration/iqra-foundation until the Flutter application builds and passes validation.

## NoorZekr-specific scope

The downstream product will retain the NoorZekr identity and add its existing features where compatible, including Persian-first localization, the existing dhikr experience/catalog, and the existing Quran data/translation work where the source and license permit. Planned additions include Persian translation speech (Android TTS fallback, with optional separately licensed recordings), Persian localization of adhkar and discovery content, the supplied ornamental SVG assets, and a redesigned NoorZekr theme.

## Technical migration note

IQRA is a Flutter application, whereas the earlier NoorZekr prototype is native Kotlin/Compose. This is a deliberate application-shell migration, not a drop-in Kotlin library integration. The upstream Android project, Flutter dependencies, bundled runtime assets, and Android platform configuration must be brought over together; copying only individual UI widgets would leave an incomplete and non-buildable app.

## Validation gate

- Flutter dependency resolution succeeds.
- Android debug and release APK builds succeed.
- Unit/widget tests and data validation pass.
- App launches on phone and tablet form factors.
- Mushaf page boundaries, page/line layout, Arabic script, translations, and bookmarks are verified.
- Audio playback, background playback, download resume/cache, and offline playback are verified.
- Persian translation speech works when a Persian TTS voice is installed and gives a clear fallback otherwise.
- About/Credits lists all upstream and third-party sources and licenses.