#!/usr/bin/env python3
"""Offline integrity checks for the Quran assets bundled with NoorZekr."""
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "app" / "src" / "main" / "assets" / "quran"
EXPECTED_TOTAL = 6236

def load_map(filename):
    payload = json.loads((ROOT / filename).read_text(encoding="utf-8"))
    records = {}
    for chapter_key, verses in payload.items():
        chapter = int(chapter_key)
        for verse in verses:
            key = (int(verse["chapter"]), int(verse["verse"]))
            if key in records:
                raise AssertionError(f"{filename}: duplicate verse {key}")
            if key[0] != chapter or not str(verse.get("text", "")).strip():
                raise AssertionError(f"{filename}: malformed verse {key}")
            records[key] = verse["text"]
    return records

def main():
    chapters_doc = json.loads((ROOT / "chapters.json").read_text(encoding="utf-8"))
    chapters = chapters_doc["chapters"]
    assert len(chapters) == 114, f"expected 114 surahs, got {len(chapters)}"
    assert [c["id"] for c in chapters] == list(range(1, 115)), "surah order/IDs are invalid"
    assert sum(c["total_verses"] for c in chapters) == EXPECTED_TOTAL, "surah verse totals do not equal 6236"

    expected = {(c["id"], n) for c in chapters for n in range(1, c["total_verses"] + 1)}
    maps = {name: load_map(name) for name in ("uthmani.json", "fa.json", "en.json")}
    for name, verses in maps.items():
        assert len(verses) == EXPECTED_TOTAL, f"{name}: expected 6236 verses, got {len(verses)}"
        assert set(verses) == expected, f"{name}: missing or unexpected verse identifiers"
    assert set(maps["uthmani.json"]) == set(maps["fa.json"]) == set(maps["en.json"])

    xml = ET.parse(ROOT / "quran-data.xml").getroot()
    pages = xml.find("./pages")
    juzs = xml.find("./juzs")
    hizbs = xml.find("./hizbs")
    assert pages is not None and juzs is not None and hizbs is not None
    page_rows = pages.findall("page")
    juz_rows = juzs.findall("juz")
    quarter_rows = hizbs.findall("quarter")
    assert len(page_rows) == 604, f"expected 604 page starts, got {len(page_rows)}"
    assert len(juz_rows) == 30, f"expected 30 juz starts, got {len(juz_rows)}"
    assert len(quarter_rows) == 240, f"expected 240 hizb-quarter starts, got {len(quarter_rows)}"
    for label, rows, expected_indexes in (
        ("pages", page_rows, list(range(1, 605))),
        ("juzs", juz_rows, list(range(1, 31))),
        ("hizb quarters", quarter_rows, list(range(1, 241))),
    ):
        indexes = [int(row.attrib["index"]) for row in rows]
        assert indexes == expected_indexes, f"{label}: indexes are missing, duplicated or unordered"
        keys = [(int(row.attrib["sura"]), int(row.attrib["aya"])) for row in rows]
        assert keys[0] == (1, 1), f"{label}: first boundary must be 1:1"
        assert keys == sorted(keys), f"{label}: boundaries are not ordered"
        assert all(key in expected for key in keys), f"{label}: boundary references an unknown verse"

    print("Quran assets valid: 114 surahs, 6,236 verses in Arabic/Persian/English, 604 pages, 30 juz, 60 hizb.")
    return 0

if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"Quran validation failed: {exc}", file=sys.stderr)
        raise
