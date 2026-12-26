<div align="center">

<img src="app/src/main/res/drawable-nodpi/noor_icon.jpg" width="112" height="112" alt="NoorZekr app icon">

# NoorZekr | نورذکر

**Qur'an reading, recitation and daily remembrance.**

[Download the latest release](https://github.com/Arvinkheradmand/NoorZekr/releases/latest) · [Report a bug](https://github.com/Arvinkheradmand/NoorZekr/issues) · [View source](https://github.com/Arvinkheradmand/NoorZekr)

</div>

---

## Explore NoorZekr

NoorZekr brings Qur'an reading, audio recitation, translations and everyday Islamic tools together in one thoughtfully designed application.

- **Qur'an:** Read the 604-page Madani Mushaf or browse verse by verse.
- **Translations and study:** Explore translations, word-by-word meanings, tafsir and search.
- **Audio recitation:** Listen to multiple reciters, control playback speed, repeat verses and follow along.
- **Reading tools:** Save bookmarks and notes, track reading plans and continue where you left off.
- **Daily remembrance:** Use adhkar, duas, hadith, tasbih and personal dhikr goals.
- **Prayer tools:** Check prayer times, Qibla direction, the Hijri calendar and prayer tracking.
- **Languages:** Persian, Arabic and English, with right-to-left layouts.
- **Platforms:** Android and Windows desktop.

## Downloads

Get the latest stable build from **[GitHub Releases](https://github.com/Arvinkheradmand/NoorZekr/releases/latest)**.

| Platform | Release asset |
| --- | --- |
| Android · Universal | `NoorZekr-Universal-release.apk` |
| Android · ARM64 | `NoorZekr-arm64-v8a-release.apk` |
| Android · ARMv7 | `NoorZekr-armeabi-v7a-release.apk` |
| Android · x86_64 | `NoorZekr-x86_64-release.apk` |
| Windows · x64 | `NoorZekr-Setup-x64.exe` |

Choose the Universal APK if you are unsure which Android package your device needs. Android updates are signed with the same persistent release certificate. The in-app updater checks published releases and selects the compatible package.

## Build from source

### Requirements

- Flutter stable and the Dart SDK version specified in `vendor/IQRA/iqra_app/pubspec.yaml`
- Java 17 or later for Android builds
- Android SDK and build tools
- Windows 10/11 with Visual Studio 2022 and the Desktop development with C++ workload for Windows builds

### Android

```bash
cd vendor/IQRA/iqra_app
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
flutter build apk --release
```

### Windows

Run the following from `vendor/IQRA/iqra_app` on a Windows development machine:

```powershell
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
flutter build windows --release
```

## Automated releases

Pushing a version tag in the format `vX.Y.Z` starts the Android and Windows release workflows. The pipelines validate the source, run Flutter analysis and tests, build optimized packages, and attach the verified installers to the matching GitHub Release.

For Android release signing, configure these repository **Actions secrets**:

| Secret | Description |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded persistent release keystore |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Signing key alias |
| `ANDROID_KEY_PASSWORD` | Signing key password |

The same keystore must be retained for every future Android update. Never commit the keystore, its passwords or the generated signing credentials to the repository.

## Credits and licensing

NoorZekr is developed and maintained by **Arvin Kheradmand**.

The application incorporates the [IQRA Flutter foundation](https://github.com/SamaOmmy/IQRA) by Sama Ommy. Upstream notices, MIT license terms and third-party attributions are preserved in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md), [the upstream notice](vendor/IQRA/NOTICE.md) and [Qur'an data sources](docs/QURAN_DATA_SOURCES.md).

---

<div align="center">

**NoorZekr · نورذکر**

</div>
