<div align="center">

<img src="vendor/IQRA/iqra_app/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="112" height="112" alt="NoorZekr app icon">

# NoorZekr | نورذکر

**A calm companion for Quran reading, recitation and daily dhikr.**

[![Android CI](https://github.com/Arvinkheradmand/NoorZekr/actions/workflows/android.yml/badge.svg?branch=main)](https://github.com/Arvinkheradmand/NoorZekr/actions/workflows/android.yml)
[![Windows CI](https://github.com/Arvinkheradmand/NoorZekr/actions/workflows/windows-desktop.yml/badge.svg?branch=main)](https://github.com/Arvinkheradmand/NoorZekr/actions/workflows/windows-desktop.yml)
[![Latest Release](https://img.shields.io/github/v/release/Arvinkheradmand/NoorZekr?display_name=tag&color=527fca)](https://github.com/Arvinkheradmand/NoorZekr/releases/latest)

[**Download latest version**](https://github.com/Arvinkheradmand/NoorZekr/releases/latest) · [Report an issue](https://github.com/Arvinkheradmand/NoorZekr/issues)

</div>

---

<div align="center">
<img src="docs/noorzekr-preview.svg" alt="Illustrative NoorZekr interface preview" width="92%">
<sub>Illustrative interface preview · Quran, prayer times and dhikr</sub>
</div>

## Features

- 604-page Madani Mushaf and verse-by-verse Quran reading.
- Persian and English translations, word meanings, tafsir and search.
- Recitation library, playback speed, verse repeat and synchronized reading.
- Bookmarks, notes, reading plans and memorisation progress.
- Adhkar, duas, hadith, tasbih and custom dhikr goals.
- Prayer times, Qibla compass, Hijri calendar and prayer tracker.
- Persian, Arabic and English interface with RTL-aware responsive layouts.
- Android and Windows desktop builds.

## Downloads

Download published builds from [GitHub Releases](https://github.com/Arvinkheradmand/NoorZekr/releases).

| Platform | Asset |
|---|---|
| Android (recommended) | `NoorZekr-Universal-release.apk` |
| Android ARM64 | `NoorZekr-arm64-v8a-release.apk` |
| Android ARMv7 | `NoorZekr-armeabi-v7a-release.apk` |
| Android x86_64 | `NoorZekr-x86_64-release.apk` |
| Windows 10/11 x64 | `NoorZekr-Setup-x64.exe` |

The in-app updater checks GitHub Releases. Android downloads the matching APK and opens the system package installer. Windows downloads and launches the installer. Android upgrades require the same application ID and persistent signing certificate as the installed build.

## Build from source

Flutter source: `vendor/IQRA/iqra_app`. Requirements: Flutter stable matching the Dart constraint in `pubspec.yaml`, Java 17 for Android, and Visual Studio 2022 with Desktop development with C++ for Windows.

```bash
cd vendor/IQRA/iqra_app
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
flutter build apk --release
```

For Windows, run `flutter build windows --release` from the same directory.

## Releases and updates

Pushing a version tag such as `v3.7.4` starts Android and Windows release pipelines. Android attaches the universal and ABI-specific APKs plus obfuscation symbols; Windows attaches the x64 installer.

Before creating an Android release tag, configure repository Actions secrets: `ANDROID_KEYSTORE_BASE64` (base64-encoded persistent JKS/PKCS12 keystore), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD`. Tag builds intentionally fail without these values so CI cannot publish an APK signed with a temporary key that cannot update an existing installation. Back up the keystore securely.

## Credits

**سازنده و توسعه‌دهنده NoorZekr: آروین خردمند**

NoorZekr incorporates the [IQRA (اقرأ)](https://github.com/SamaOmmy/IQRA) Flutter foundation by Sama Ommy. Upstream MIT licensing and third-party attributions are retained in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md), [the upstream notice](vendor/IQRA/NOTICE.md), and [content sources](docs/QURAN_DATA_SOURCES.md).
