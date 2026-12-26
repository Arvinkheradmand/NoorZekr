# NoorZekr Quran data provenance

## Bundled data

The offline reader currently supports the three UI locales already present in NoorZekr:

| App locale | Reader content | Edition / publisher |
|---|---|---|
| `ar` | Arabic Uthmani text only; no translation is displayed | Tanzil Uthmani |
| `fa` | Arabic Uthmani + Persian translation | `persian_ih`, Rowwad Translation Center, in cooperation with Rabwah Dawah Association, Islamic Content Service Association in Languages and IslamHouse.com; QuranEnc version 1.1.3 |
| `en` | Arabic Uthmani + English translation | Saheeh International, issued by Noor International Center; QuranEnc version 1.1.2 |

The reader intentionally does not invent a fallback translation. If a future app locale has no approved bundled translation, the application must show Arabic only and identify the translation as unavailable rather than displaying another language as if it matched.

## Source snapshots and revisions

- Aggregation repository: [risan/quran-json](https://github.com/risan/quran-json)
- Pinned source commit: `f32a94c1d49f60ac7e2c711a67e386042bfc5a3f` (2026-12-20)
- Source files: `data/tanzil/uthmani.json`, `data/tanzil/chapters.json`, `data/quranenc/persian_ih.json`, `data/quranenc/english_saheeh.json`.
- Tanzil metadata: `quran-data.xml`, sourced from [Tanzil metadata](https://tanzil.net/res/text/metadata/quran-data.xml), snapshot mirrored at `sarfraznawaz2005/quran-cli` commit `e0e94e48721984b7a4e1b1c92a1ef06f15aa9b0d`.
- Bundled app assets: `app/src/main/assets/quran/`.

The source snapshot contains 114 ordered surahs and 6,236 verse records in each of the Arabic, Persian and English datasets. Page boundaries are taken from the Tanzil metadata and are not calculated from verse counts. The metadata includes 604 page starts, 30 juz starts and 240 quarter-hizb starts; the reader exposes the 60 full hizb divisions by using every fourth quarter boundary.

## Licensing and attribution

- **Arabic text and Tanzil chapter metadata:** Tanzil Quran Text, Copyright (C) 2007–2021 Tanzil Project, Creative Commons Attribution 3.0. Tanzil permits verbatim redistribution and prohibits changing the text. The Arabic text is bundled unchanged. Source: [Tanzil text licence](https://tanzil.net/docs/text_license).
- **Persian and English translations:** QuranEnc permits downloading and verbatim republication subject to its API terms. NoorZekr preserves the publisher, edition and version above and does not modify the translations. Source: [QuranEnc API terms](https://quranenc.com/en/home/api).
- **Aggregation and source snapshot repository:** [quran-json](https://github.com/risan/quran-json), CC BY-SA 4.0. Its source registry and licence notes are available in that repository.

The exact QuranEnc edition identifiers are `persian_ih` and `english_saheeh`. These are not machine translations. Do not edit the text in place; update by importing a new upstream snapshot, checking its terms, retaining the edition attribution/version, and running the validation script.

## Data layout

- `chapters.json`: canonical surah IDs, Arabic names, English meaning/transliteration, revelation type and verse counts.
- `uthmani.json`: Arabic text keyed by chapter and verse.
- `fa.json`: QuranEnc Persian translation keyed by the same chapter/verse IDs.
- `en.json`: QuranEnc Saheeh International translation keyed by the same chapter/verse IDs.
- `quran-data.xml`: page, juz and hizb-quarter boundary metadata.

The app reads the bundled assets locally. No network request is required for reading.

## Validation

Run:

```bash
python3 scripts/validate_quran_data.py
```

The check verifies the 114-surah order, per-surah verse totals, 6,236 unique and matching verse identifiers in all three text datasets, 604 ordered page starts, 30 juz starts and 240 ordered quarter-hizb starts. It also checks that every boundary points to a real verse.

## Reader behavior

The reader restores the last visible verse and page, allows direct navigation by surah/ayah/page/juz/hizb, and stores both verse and page bookmarks locally. Arabic verses and available translations are selectable for copying. Arabic UI mode deliberately omits translation text.
