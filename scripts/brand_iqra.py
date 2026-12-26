#!/usr/bin/env python3
"""Apply NoorZekr identity to the pinned IQRA Flutter checkout, preserving upstream attribution."""
from pathlib import Path
import importlib.util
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
for component in ("MainActivity", "AdhanService", "AdhanReceiver", "AdhanBootReceiver", "DownloadClickReceiver"):
    replace_once(
        MANIFEST,
        f'android:name="com.samaommy.iqra.{component}"',
        f'android:name="ir.noorzekr.app.{component}"',
    )

# Keep the Kotlin package aligned with the branded Gradle namespace and manifest.
OLD_KOTLIN = APP / "android" / "app" / "src" / "main" / "kotlin" / "com" / "samaommy" / "iqra"
NEW_KOTLIN = APP / "android" / "app" / "src" / "main" / "kotlin" / "ir" / "noorzekr" / "app"
if OLD_KOTLIN.exists():
    NEW_KOTLIN.mkdir(parents=True, exist_ok=True)
    for kotlin_file in sorted(OLD_KOTLIN.glob("*.kt")):
        replace_once(kotlin_file, "package com.samaommy.iqra", "package ir.noorzekr.app")
        if kotlin_file.name == "MainActivity.kt":
            replace_once(kotlin_file, '?: "IQRA"', '?: "NoorZekr"')
            replace_once(
                kotlin_file,
                '?: "Prayer reminders are working."',
                '?: when (java.util.Locale.getDefault().language) { "fa" -> "یادآوری اوقات نماز فعال است."; "ar" -> "تذكيرات الصلاة تعمل."; else -> "Prayer reminders are working." }',
            )
        elif kotlin_file.name == "Downloads.kt":
            replace_once(
                kotlin_file,
                '.setTitle("IQRA update")',
                '.setTitle(when (java.util.Locale.getDefault().language) { "fa" -> "به‌روزرسانی نورذکر"; "ar" -> "تحديث نورذكر"; else -> "NoorZekr update" })',
            )
        elif kotlin_file.name == "ShareTargets.kt":
            replace_once(kotlin_file, '"Pictures/IQRA"', '"Pictures/NoorZekr"')
        elif kotlin_file.name == "Adhan.kt":
            replace_once(
                kotlin_file,
                'intent.getStringExtra("title") ?: "Prayer time"',
                'intent.getStringExtra("title") ?: when (java.util.Locale.getDefault().language) { "fa" -> "وقت نماز"; "ar" -> "وقت الصلاة"; else -> "Prayer time" }',
            )
            replace_once(
                kotlin_file,
                'intent?.getStringExtra("title") ?: "Prayer time"',
                'intent?.getStringExtra("title") ?: when (java.util.Locale.getDefault().language) { "fa" -> "وقت نماز"; "ar" -> "وقت الصلاة"; else -> "Prayer time" }',
            )
            replace_once(
                kotlin_file,
                'NotificationChannel("adhan_live", "Adhan playing", NotificationManager.IMPORTANCE_HIGH).apply { setSound(null, null); description = "Shown while the call to prayer plays" }',
                'NotificationChannel("adhan_live", when (java.util.Locale.getDefault().language) { "fa" -> "پخش اذان"; "ar" -> "تشغيل الأذان"; else -> "Adhan playing" }, NotificationManager.IMPORTANCE_HIGH).apply { setSound(null, null); description = when (java.util.Locale.getDefault().language) { "fa" -> "هنگام پخش اذان نمایش داده می‌شود"; "ar" -> "يظهر أثناء تشغيل الأذان"; else -> "Shown while the call to prayer plays" } }',
            )
            replace_once(
                kotlin_file,
                'NotificationChannel("adhan_note", "Prayer times", NotificationManager.IMPORTANCE_DEFAULT).apply { description = "A note when a prayer time begins" }',
                'NotificationChannel("adhan_note", when (java.util.Locale.getDefault().language) { "fa" -> "اوقات نماز"; "ar" -> "أوقات الصلاة"; else -> "Prayer times" }, NotificationManager.IMPORTANCE_DEFAULT).apply { description = when (java.util.Locale.getDefault().language) { "fa" -> "هنگام آغاز وقت نماز یادآوری می‌شود"; "ar" -> "يظهر عند دخول وقت الصلاة"; else -> "A note when a prayer time begins" } }',
            )
        target = NEW_KOTLIN / kotlin_file.name
        if target.exists():
            raise SystemExit(f"Duplicate Kotlin source while branding: {target}")
        kotlin_file.replace(target)
    OLD_KOTLIN.rmdir()
    for parent in (OLD_KOTLIN.parent, OLD_KOTLIN.parent.parent):
        try:
            parent.rmdir()
        except OSError:
            pass
elif NEW_KOTLIN.exists():
    for kotlin_file in NEW_KOTLIN.glob("*.kt"):
        replace_once(kotlin_file, "package com.samaommy.iqra", "package ir.noorzekr.app")

# Give the Windows desktop executable and its file metadata the same identity.
WINDOWS_CMAKE = APP / "windows" / "CMakeLists.txt"
WINDOWS_MAIN = APP / "windows" / "runner" / "main.cpp"
WINDOWS_RC = APP / "windows" / "runner" / "Runner.rc"
replace_once(WINDOWS_CMAKE, 'set(BINARY_NAME "iqra")', 'set(BINARY_NAME "NoorZekr")')
replace_once(WINDOWS_MAIN, 'window.Create(L"IQRA", origin, size)', 'window.Create(L"NoorZekr", origin, size)')
for old, new in (
    ('VALUE "CompanyName", "Sama Ommy" "\\0"', 'VALUE "CompanyName", "NoorZekr" "\\0"'),
    ('VALUE "FileDescription", "IQRA" "\\0"', 'VALUE "FileDescription", "NoorZekr" "\\0"'),
    ('VALUE "InternalName", "iqra" "\\0"', 'VALUE "InternalName", "NoorZekr" "\\0"'),
    ('VALUE "LegalCopyright", "Copyright (C) 2026 Sama Ommy. MIT licence." "\\0"', 'VALUE "LegalCopyright", "Copyright (C) 2026 Arvin Kheradmand; IQRA components by Sama Ommy under MIT." "\\0"'),
    ('VALUE "OriginalFilename", "iqra.exe" "\\0"', 'VALUE "OriginalFilename", "NoorZekr.exe" "\\0"'),
    ('VALUE "ProductName", "IQRA" "\\0"', 'VALUE "ProductName", "NoorZekr" "\\0"'),
):
    replace_once(WINDOWS_RC, old, new)

# When Pillow is available, use the NoorZekr Android launcher artwork for the Windows icon.
# The Android workflow does not need Pillow; the Windows packaging workflow installs it.
if importlib.util.find_spec("PIL") is not None:
    from PIL import Image
    icon_source = ROOT / "app" / "src" / "main" / "res" / "drawable-nodpi" / "noor_icon.jpg"
    icon_target = APP / "windows" / "runner" / "resources" / "app_icon.ico"
    from PIL import ImageDraw
    with Image.open(icon_source) as source:
        image = source.convert("RGBA")
        # Use a transparent rounded-square silhouette so the Windows icon
        # keeps NoorZekr's native artwork without a hard rectangular edge.
        side = min(image.size)
        left = (image.width - side) // 2
        top = (image.height - side) // 2
        image = image.crop((left, top, left + side, top + side)).resize((256, 256), Image.Resampling.LANCZOS)
        mask = Image.new("L", (256, 256), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, 255, 255), radius=54, fill=255)
        image.putalpha(mask)
        image.save(icon_target, format="ICO", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])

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
needle = "      case 'fakeupdate':\n"
replacement = "      // ignore: invalid_use_of_visible_for_testing_member\n" + needle
if "case 'fakeupdate':" in dev_source and "ignore: invalid_use_of_visible_for_testing_member" not in dev_source:
    if needle not in dev_source:
        raise SystemExit("DevHook lint anchor not found")
    DEV_HOOK.write_text(dev_source.replace(needle, replacement, 1), encoding="utf-8")

print("NoorZekr identity applied (applicationId=ir.noorzekr.app); upstream credits are untouched.")
