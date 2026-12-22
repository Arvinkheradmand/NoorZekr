#!/usr/bin/env python3
"""Apply NoorZekr identity to the pinned IQRA Flutter checkout, preserving upstream attribution."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "vendor" / "IQRA" / "iqra_app"
GRADLE = APP / "android" / "app" / "build.gradle.kts"
MANIFEST = APP / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
MAIN = APP / "lib" / "main.dart"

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

# Update only exact quoted product-name literals; do not rewrite source credits,
# package names, licence notices, URLs or explanatory references to IQRA.
for dart_file in (APP / "lib").rglob("*.dart"):
    source = dart_file.read_text(encoding="utf-8")
    branded = re.sub(r"""(['"])IQRA\1""", lambda m: m.group(1) + "NoorZekr" + m.group(1), source)
    if branded != source:
        dart_file.write_text(branded, encoding="utf-8")

# Keep the upstream debug-only update hook, but make its intentional test API use explicit.
DEV_HOOK = APP / "lib" / "dev" / "dev_hook.dart"
dev_source = DEV_HOOK.read_text(encoding="utf-8")
needle = "      case 'fakeupdate':\\n"
replacement = "      // ignore: invalid_use_of_visible_for_testing_member\\n" + needle
if "case 'fakeupdate':" in dev_source and "ignore: invalid_use_of_visible_for_testing_member" not in dev_source:
    if needle not in dev_source:
        raise SystemExit("DevHook lint anchor not found")
    DEV_HOOK.write_text(dev_source.replace(needle, replacement, 1), encoding="utf-8")

print("NoorZekr identity applied (applicationId=ir.noorzekr.app); upstream credits are untouched.")
