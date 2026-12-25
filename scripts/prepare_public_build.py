#!/usr/bin/env python3
"""Remove separately licensed Madani mushaf assets from public release builds.

The source checkout is disposable in CI. Local builds should use
vendor/IQRA/scripts/build-flutter.ps1, which stashes and restores these files.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "vendor" / "IQRA" / "iqra_app"
FONT_DIR = APP / "assets" / "fonts" / "mushaf"
QCF_FILE = APP / "assets" / "qcf" / "qcf.json"


def main() -> None:
    removed_fonts = []
    if FONT_DIR.is_dir():
        for font in sorted(FONT_DIR.glob("*.ttf")):
            font.unlink()
            removed_fonts.append(font.name)

    removed_qcf = QCF_FILE.exists()
    if removed_qcf:
        QCF_FILE.unlink()

    if removed_fonts or removed_qcf:
        print(
            "Prepared public build: removed "
            f"{len(removed_fonts)} licensed font files and "
            f"{'the licensed QCF glyph data' if removed_qcf else 'no QCF glyph data'}."
        )
    else:
        print("Public build assets already clean; no licensed files were found.")


if __name__ == "__main__":
    main()
