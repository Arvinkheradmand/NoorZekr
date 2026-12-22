# NoorZekr Flutter migration

## Decision

The new application foundation is [SamaOmmy/IQRA](https://github.com/SamaOmmy/IQRA), pinned to upstream commit
`4cc11f4d9befab7cde694dfb7e9b44f96257ca34`. IQRA is a Flutter/Dart Android and desktop application released under MIT.
Its application code is reused with attribution; this repository does not claim authorship of upstream code.

The existing Kotlin/Jetpack Compose application remains available on `feature/quran-reader`. This migration is isolated
on `feature/flutter-iqra-foundation` until the Flutter build, branding, feature merge and data/licence audit pass.

## Why a full Flutter app checkout

IQRA's reader, audio engine, download manager, media session, offline store, responsive shell, translations, tafsir,
discover library and adhkar are implemented as one coherent Flutter application. Importing individual Dart widgets into
the existing Compose app would not work: Dart code needs the Flutter runtime and its own Android host. The migration
therefore builds IQRA as the application shell and preserves the original NoorZekr branch while features are ported.

## Included upstream capabilities

- 604-page Madani Mushaf with 15-line layout and responsive two-page spread.
- Recitation playback, background media session, lock-screen controls, audio caching and downloads.
- Multiple translations and tafsir, word-by-word data, bookmarks, notes, review and memorisation tools.
- Hisn al-Muslim, morning/evening adhkar, tasbih, duas, hadith, prayer tools and offline content.
- Adaptive layouts for phones, tablets and desktop windows.

## NoorZekr-specific work to merge

- Preserve the current NoorZekr identity, launcher icon, Persian-first localization and project metadata.
- Port the existing custom Dhikr catalog and any user-facing counter/history behaviour not already covered by IQRA.
- Add Persian translation speech as a first-class playback mode. Prefer licensed recorded Persian audio where available;
  provide Android Persian Text-to-Speech as a fallback, with clear voice availability handling.
- Integrate the supplied SVG page ornaments only in the custom reader theme, without altering the Mushaf glyph layout.
- Audit every bundled text, translation, font, audio recording and image separately. The MIT application-code licence
  does not relicense third-party Quran content or audio.
- Add a dedicated About/Credits page listing Arvin Kheradmand as NoorZekr maintainer and the original IQRA author,
  contributors, data publishers and package licences.

## Build

The workflow `.github/workflows/flutter-iqra-android.yml` checks out this repository and the pinned IQRA source,
applies the NoorZekr Android application ID/name overlay, runs Flutter analysis/tests and produces a debug APK.
It is manual-only until the migration and NoorZekr feature merge are ready; it does not replace the existing Kotlin build.

## Licensing

Keep the upstream `LICENSE` and `NOTICE.md` intact in the checked-out source. Preserve all upstream notices in
redistributed source and builds. Any code taken from AGPL projects (including Bayaan or Noor-Ul-Huda) must be treated
as a separate licence review; do not copy their implementation into the MIT-based codebase without a compatible plan.
