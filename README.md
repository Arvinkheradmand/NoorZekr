# NoorZekr | نورذکر

**A Quran, recitation and dhikr application for Android.**

- **Developer:** آروین خردمند (Arvin Kheradmand)
- **Application foundation:** [IQRA (اقرأ)](https://github.com/SamaOmmy/IQRA) by Sama Ommy
- **Upstream revision:** `4cc11f4d9befab7cde694dfb7e9b44f96257ca34`
- **Flutter application:** [`vendor/IQRA/iqra_app`](vendor/IQRA/iqra_app)

NoorZekr incorporates the complete IQRA source tree and retains its original MIT licence, copyright notice and third-party content notices. NoorZekr-specific branding and modifications are maintained separately. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [the upstream notice](vendor/IQRA/NOTICE.md).

## Included capabilities

The imported Flutter foundation includes:

- The 604-page Madani Mushaf layout, page navigation and responsive reading views.
- Quran text, translations (including Persian editions), word-by-word meanings, transliteration and tafsir.
- Recitation playback, reciter selection, verse repetition, playback speed and synchronized word highlighting.
- Bookmarks, notes, memorisation and reading progress.
- Adhkar, duas, hadith and curated Islamic reading content.
- Prayer-time calculations, Qibla compass, adhan/reminders, Hijri calendar and tasbih.
- Search, sharing, themes and reading settings.

The upstream project documents its translation and content sources in `vendor/IQRA/NOTICE.md`. English, Persian and Arabic interface locales are available, including right-to-left direction and localized main navigation labels. Selecting Persian defaults the verse translation to Persian; selecting Arabic suppresses the extra translation beneath the Arabic verse. Translation of every screen and dialog is still in progress, so some interface text remains English.

## Build the Android app

Install the Flutter SDK compatible with the Dart constraint in `vendor/IQRA/iqra_app/pubspec.yaml`, then run:

```bash
cd vendor/IQRA/iqra_app
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
flutter build apk --debug
```

The Android workflow runs on pushes to `feature/flutter-iqra-foundation` and can also be started manually. It builds from the committed `vendor/IQRA` source and does not replace the committed application with a temporary upstream checkout.

## Fonts

The application UI uses the bundled **Vazirmatn** family (Regular, Medium, SemiBold and Bold), licensed under SIL Open Font License 1.1. The Quran/Mushaf reading fonts remain separately configured so the UI font does not replace the Arabic script font.

## Credits

**سازنده و توسعه‌دهنده NoorZekr: آروین خردمند**

IQRA's original authorship and MIT licence remain credited. NoorZekr is an independent downstream project and is not presented as the original IQRA application.


## Windows desktop

The Flutter desktop build currently targets **Windows 10/11 x64** and is packaged as `NoorZekr-Setup-x64.exe`. See [Windows compatibility and installer notes](docs/WINDOWS_SUPPORT.md). Windows 7, Windows 8.1 and 32-bit Windows are not claimed as supported by the current Flutter engine.
