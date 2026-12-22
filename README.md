# NoorZekr

A Persian-first Islamic companion application maintained by **Arvin Kheradmand**.

## Current development direction

The integration/iqra-foundation branch migrates the Android app to the Flutter-based [IQRA](https://github.com/SamaOmmy/IQRA) foundation under its MIT license, retaining all upstream author notices and third-party content attributions. The migration is tracked in [docs/IQRA_MIGRATION.md](docs/IQRA_MIGRATION.md).

## Planned NoorZekr additions

- Persian-first interface and translations.
- The existing NoorZekr dhikr counter/catalog, integrated with the upstream adhkar library.
- Quran reader, tafsir, bookmarks, search, and offline reading.
- Reciter library, background audio, download manager, and offline playback.
- Persian translation read-aloud using Android text-to-speech, with optional separately licensed recordings.
- Responsive phone, tablet, and large-screen layouts.
- NoorZekr visual identity and the supplied ornamental assets.

## Credits and licensing

- Upstream application foundation: [IQRA by Sama Ommy](https://github.com/SamaOmmy/IQRA), MIT License. See [IQRA-LICENSE](IQRA-LICENSE) and [IQRA-NOTICE.md](IQRA-NOTICE.md).
- Quran text, translations, tafsir, fonts, recitations, and other media remain subject to their own source-specific terms. See [IQRA-NOTICE.md](IQRA-NOTICE.md) and [docs/QURAN_DATA_SOURCES.md](docs/QURAN_DATA_SOURCES.md).

## Validation

The previous native prototype's Quran corpus validator remains available at scripts/validate_quran_data.py. Flutter migration validation and Android builds will be added to CI after the Flutter source tree has been integrated.