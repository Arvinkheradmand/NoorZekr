# NoorZekr

Offline multilingual Android dhikr counter.

## Continuous integration

GitHub Actions builds the debug APK and runs unit tests on pushes to `main`.

## Quran reader

The `feature/quran-reader` branch adds an offline Quran reader. Data provenance and redistribution terms are documented in [docs/QURAN_DATA_SOURCES.md](docs/QURAN_DATA_SOURCES.md). Run `python3 scripts/validate_quran_data.py` to validate the bundled corpus before building.
