#!/usr/bin/env python3
"""Build single-file library.lua from modular sources under src/.

Usage:
    python3 tools/build.py          # build library.lua
    python3 tools/build.py --check  # verify library.lua matches src/
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "src"
OUT_FILE = ROOT / "library.lua"

GENERATED_BANNER = (
    "-- GENERATED FILE: Built from src/ by tools/build.py.\n"
    "-- Edit modules under src/ instead of modifying library.lua directly.\n"
)


def collect_parts() -> list[tuple[str, str]]:
    shared_dir = SRC_DIR / "shared"
    runtime_dir = SRC_DIR / "runtime"
    public_file = SRC_DIR / "public.lua"

    if not shared_dir.is_dir() or not runtime_dir.is_dir() or not public_file.is_file():
        raise SystemExit("Error: expected src/shared/, src/runtime/, and src/public.lua to exist.")

    parts: list[tuple[str, str]] = []
    for p in sorted(shared_dir.glob("*.lua")):
        rel = p.relative_to(ROOT).as_posix()
        parts.append((rel, p.read_text(encoding="utf-8").rstrip("\n")))

    runtime_chunks: list[str] = []
    wrap_file = SRC_DIR / "runtime_wrap.lua"
    for p in sorted(runtime_dir.glob("*.lua")):
        rel = p.relative_to(ROOT).as_posix()
        body = p.read_text(encoding="utf-8").rstrip("\n")
        runtime_chunks.append(f"-- ===== {rel} =====\n{body}")

    joined_runtime = "\n\n".join(runtime_chunks)
    if wrap_file.is_file():
        template = wrap_file.read_text(encoding="utf-8").rstrip("\n")
        if "-- {{RUNTIME_BODY}}" not in template:
            raise SystemExit("Error: src/runtime_wrap.lua must contain '-- {{RUNTIME_BODY}}'")
        wrapped = template.replace("-- {{RUNTIME_BODY}}", joined_runtime)
        parts.append(("src/runtime_wrap.lua", wrapped))
    else:
        parts.append(("src/runtime/*", joined_runtime))

    pub_rel = public_file.relative_to(ROOT).as_posix()
    parts.append((pub_rel, public_file.read_text(encoding="utf-8").rstrip("\n")))
    return parts


def build_source() -> str:
    parts = collect_parts()
    blocks: list[str] = [GENERATED_BANNER.rstrip("\n")]
    for rel, content in parts:
        if rel == "src/runtime/*":
            blocks.append(content)
        else:
            blocks.append(f"-- ===== {rel} =====\n{content}")
    return "\n\n".join(blocks) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description="Build single-file library.lua from src/.")
    parser.add_argument("--check", action="store_true", help="Verify library.lua is up-to-date with src/")
    args = parser.parse_args()

    expected = build_source()

    if args.check:
        if not OUT_FILE.is_file():
            print("FAIL: library.lua does not exist.", file=sys.stderr)
            return 1
        actual = OUT_FILE.read_text(encoding="utf-8")
        if actual != expected:
            print(
                "FAIL: library.lua is out of sync with src/. Run `python3 tools/build.py` to rebuild.",
                file=sys.stderr,
            )
            return 1
        print("OK: library.lua matches src/.")
        return 0

    OUT_FILE.write_text(expected, encoding="utf-8")
    line_count = expected.count("\n")
    print(f"Built {OUT_FILE.relative_to(ROOT)} ({line_count} lines).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
