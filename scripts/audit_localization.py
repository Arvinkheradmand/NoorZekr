#!/usr/bin/env python3
"""Audit Persian and Arabic translation coverage for NoorZekr's bundled content.

Run with --strict in the final release gate. Without --strict it prints the
coverage report and exits successfully so incomplete translation work can be
tracked without breaking intermediate development builds.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "vendor" / "IQRA" / "iqra_app"
DATA = APP / "assets" / "data"


def read_json(path: Path) -> Any:
    with path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def present(value: Any) -> bool:
    if value is None or value == "":
        return False
    if isinstance(value, list):
        return bool(value) and all(present(item) for item in value)
    return True


def list_coverage(source: list[Any], translated: list[Any]) -> int:
    return sum(1 for item in translated if present(item)) if len(source) == len(translated) else sum(
        1 for index, item in enumerate(translated[: len(source)]) if present(item)
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--strict", action="store_true", help="exit non-zero when any required translation is missing")
    args = parser.parse_args()

    content = read_json(DATA / "content.json")
    discover = content.get("discover", {})
    stories = discover.get("stories", [])
    deep = discover.get("deep", {})

    core_missing = {"fa": 0, "ar": 0}
    deep_sections = {"source": 0, "fa": 0, "ar": 0}
    deep_facts = {"source": 0, "fa": 0, "ar": 0}
    deep_story_gaps = 0

    for story in stories:
        paragraphs = story.get("p", [])
        lessons = story.get("l", [])
        for language in ("fa", "ar"):
            if not present(story.get(f"{language}Title")):
                core_missing[language] += 1
            if len(story.get(f"{language}P", [])) != len(paragraphs) or not all(
                present(item) for item in story.get(f"{language}P", [])
            ):
                core_missing[language] += 1
            if lessons and (
                len(story.get(f"{language}L", [])) != len(lessons)
                or not all(present(item) for item in story.get(f"{language}L", []))
            ):
                core_missing[language] += 1

        detail = deep.get(story.get("id"), {})
        sections = detail.get("s", [])
        facts = detail.get("facts", [])
        deep_sections["source"] += len(sections)
        deep_facts["source"] += len(facts)
        for language in ("fa", "ar"):
            translated_sections = detail.get(f"{language}S", [])
            translated_facts = detail.get(f"{language}Facts", [])
            valid_sections = [
                item for source, item in zip(sections, translated_sections)
                if isinstance(item, dict)
                and present(item.get("h"))
                and len(item.get("t", [])) == len(source.get("t", []))
                and all(present(text) for text in item.get("t", []))
            ]
            valid_facts = [
                item for item in translated_facts
                if isinstance(item, list) and len(item) >= 2 and all(present(value) for value in item[:2])
            ]
            deep_sections[language] += len(valid_sections)
            deep_facts[language] += len(valid_facts)

        language_has_gap = False
        for language in ("fa", "ar"):
            translated_sections = detail.get(f"{language}S", [])
            translated_facts = detail.get(f"{language}Facts", [])
            if sections and (
                len(translated_sections) != len(sections)
                or any(
                    not isinstance(item, dict)
                    or not present(item.get("h"))
                    or len(item.get("t", [])) != len(source.get("t", []))
                    or not all(present(text) for text in item.get("t", []))
                    for source, item in zip(sections, translated_sections)
                )
            ):
                language_has_gap = True
            if facts and (
                len(translated_facts) != len(facts)
                or any(
                    not isinstance(item, list)
                    or len(item) < 2
                    or not all(present(value) for value in item[:2])
                    for item in translated_facts
                )
            ):
                language_has_gap = True
        if language_has_gap:
            deep_story_gaps += 1

    guides = content.get("guides", [])
    guide_gaps = {"fa": 0, "ar": 0}
    for guide in guides:
        for language in ("fa", "ar"):
            if not present(guide.get(f"{language}Title")):
                guide_gaps[language] += 1
            if guide.get("blurb") and not present(guide.get(f"{language}Blurb")):
                guide_gaps[language] += 1
        for step in guide.get("steps", []):
            source_text = step.get("t", [])
            for language in ("fa", "ar"):
                if not present(step.get(f"{language}H")):
                    guide_gaps[language] += 1
                translated = step.get(f"{language}T", [])
                if len(translated) != len(source_text) or not all(present(item) for item in translated):
                    guide_gaps[language] += 1

    hadith = read_json(DATA / "discover" / "hadith.json")
    hadith_gaps = {
        "fa": sum(not present(item.get("faTitle")) or not present(item.get("faEn")) for item in hadith),
        "ar": sum(not present(item.get("arTitle")) or not present(item.get("ar")) for item in hadith),
    }
    def explanation_is_complete(item: dict[str, Any], language: str) -> bool:
        source = item.get("x")
        translated = item.get(f"{language}X")
        if not isinstance(source, dict) or not isinstance(translated, dict):
            return False
        for level in ("s", "m", "l"):
            source_parts = source.get(level, [])
            translated_parts = translated.get(level, [])
            if len(source_parts) != len(translated_parts) or not all(present(part) for part in translated_parts):
                return False
        return True

    hadith_explanation_gaps = {
        language: sum(
            isinstance(item.get("x"), dict) and not explanation_is_complete(item, language)
            for item in hadith
        )
        for language in ("fa", "ar")
    }

    nawawi_notes = discover.get("nawawi", [])
    nawawi_note_gaps = {
        "fa": sum(not present(item.get("faT")) for item in nawawi_notes if isinstance(item, dict)),
        "ar": sum(not present(item.get("arT")) for item in nawawi_notes if isinstance(item, dict)),
    }
    moments = discover.get("moments", [])
    moment_gaps = {
        "fa": sum(not present(item.get("faTitle")) for item in moments),
        "ar": sum(not present(item.get("arTitle")) for item in moments),
    }
    fasting = discover.get("fasting", [])
    fasting_gaps = {
        language: sum(
            not present(item.get(f"{language}T"))
            or not present(item.get(f"{language}N"))
            or not present(item.get(f"{language}S"))
            for item in fasting
        )
        for language in ("fa", "ar")
    }
    occasions = discover.get("occasions", [])
    occasion_gaps = {
        language: sum(
            not present(item.get(f"{language}Name"))
            or not present(item.get(f"{language}Note"))
            for item in occasions
        )
        for language in ("fa", "ar")
    }
    collections = discover.get("collections", [])
    collection_gaps = {
        "fa": sum(not present(item.get("faTitle")) or not present(item.get("faBlurb")) for item in collections),
        "ar": sum(not present(item.get("arTitle")) or not present(item.get("arBlurb")) for item in collections),
    }
    names = discover.get("names", [])
    name_gaps = {
        "fa": sum(len(item) < 4 or not present(item[3]) for item in names),
        "ar": sum(len(item) < 5 or not present(item[4]) for item in names),
    }

    hisn = read_json(DATA / "discover" / "hisn.json")
    hisn_gaps = {
        "fa": sum(not present(chapter.get("faTitle")) for chapter in hisn)
        + sum(not present(item.get("fa")) for chapter in hisn for item in chapter.get("items", [])),
        "ar": sum(not present(chapter.get("arTitle")) for chapter in hisn)
        + sum(not present(item.get("ar")) for chapter in hisn for item in chapter.get("items", [])),
    }

    azkar = read_json(DATA / "discover" / "azkar.json")
    nawawi = read_json(DATA / "discover" / "nawawi.json")
    azkar_gaps = {
        "fa": sum(not present(item.get("fa")) for item in azkar),
        "ar": sum(not present(item.get("ar")) for item in azkar),
    }
    nawawi_gaps = {
        "fa": sum(not present(item.get("fa")) for item in nawawi),
        "ar": sum(not present(item.get("ar")) for item in nawawi),
    }

    report = {
        "stories": {
            "count": len(stories),
            "core_missing": core_missing,
            "deep_stories_with_gaps": deep_story_gaps,
            "deep_sections": deep_sections,
            "deep_facts": deep_facts,
        },
        "guides": {"count": len(guides), "missing": guide_gaps},
        "hadith": {"count": len(hadith), "missing": hadith_gaps, "explanation_gaps": hadith_explanation_gaps},
        "nawawi_notes": {"count": sum(isinstance(item, dict) for item in nawawi_notes), "missing": nawawi_note_gaps},
        "moments": {"count": len(moments), "missing": moment_gaps},
        "fasting": {"count": len(fasting), "missing": fasting_gaps},
        "occasions": {"count": len(occasions), "missing": occasion_gaps},
        "collections": {"count": len(collections), "missing": collection_gaps},
        "names": {"count": len(names), "missing": name_gaps},
        "hisn": {"chapters": len(hisn), "missing": hisn_gaps},
        "azkar": {"count": len(azkar), "missing": azkar_gaps},
        "nawawi": {"count": len(nawawi), "missing": nawawi_gaps},
        "surah_introductions": {
            "fa": len(content.get("surahIntrosFa", {})),
            "ar": len(content.get("surahIntrosAr", {})),
        },
    }
    print(json.dumps(report, ensure_ascii=False, indent=2))

    has_gaps = (
        any(core_missing.values())
        or deep_story_gaps > 0
        or any(guide_gaps.values())
        or any(hadith_gaps.values())
        or any(hadith_explanation_gaps.values())
        or any(nawawi_note_gaps.values())
        or any(moment_gaps.values())
        or any(fasting_gaps.values())
        or any(occasion_gaps.values())
        or any(collection_gaps.values())
        or any(name_gaps.values())
        or any(hisn_gaps.values())
        or any(azkar_gaps.values())
        or any(nawawi_gaps.values())
        or len(content.get("surahIntrosFa", {})) < 114
        or len(content.get("surahIntrosAr", {})) < 114
    )
    return 1 if args.strict and has_gaps else 0


if __name__ == "__main__":
    raise SystemExit(main())
