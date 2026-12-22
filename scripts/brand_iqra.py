#!/usr/bin/env python3
"""Apply NoorZekr Android identity to the pinned IQRA Flutter checkout."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "vendor" / "IQRA" / "iqra_app"
GRADLE = APP / "android" / "app" / "build.gradle.kts"
MANIFEST = APP / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
MAIN = APP / "lib" / "main.dart"
SHELL = APP / "lib" / "ui" / "shell.dart"

def replace_once(path: Path, old: str, new: str) -> None:
    source = path.read_text(encoding="utf-8")
    if new in source:
        return
    if old not in source:
        raise SystemExit(f"Branding anchor not found in {path}: {old!r}")
    path.write_text(source.replace(old, new, 1), encoding="utf-8")

replace_once(GRADLE, 'namespace = "com.samaommy.iqra"', 'namespace = "ir.noorzekr.app"')
replace_once(GRADLE, 'applicationId = "com.samaommy.iqra"', 'applicationId = "ir.noorzekr.app"')
replace_once(MANIFEST, 'android:label="IQRA"', 'android:label="NoorZekr"')
replace_once(MAIN, "title: 'IQRA',", "title: 'NoorZekr',")
replace_once(MAIN, "debugPrint('IQRA error:", "debugPrint('NoorZekr error:")
replace_once(SHELL, "('Today', Icons.wb_sunny_outlined", "('Today', Icons.wb_sunny_outlined")
print("NoorZekr Android identity applied (applicationId=ir.noorzekr.app).")
