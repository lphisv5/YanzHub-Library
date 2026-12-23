#!/usr/bin/env python3
"""Headless Luau test runner for YanzHub-Library.

Bundles tests/mock/json.luau + tests/mock/roblox.luau + embedded library/examples
sources + each tests/specs/*_spec.luau file, and runs via the `luau` CLI.
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MOCK_JSON = ROOT / "tests" / "mock" / "json.luau"
MOCK_ROBLOX = ROOT / "tests" / "mock" / "roblox.luau"
SPECS_DIR = ROOT / "tests" / "specs"
LIBRARY_PATH = ROOT / "library.lua"
EXAMPLES_PATH = ROOT / "examples.lua"


def find_luau() -> str:
    env_bin = os.environ.get("LUAU_BIN")
    if env_bin and Path(env_bin).is_file():
        return env_bin
    in_path = shutil.which("luau")
    if in_path:
        return in_path
    home_tool = Path.home() / "tools" / "luau"
    if home_tool.is_file():
        return str(home_tool)
    raise SystemExit("Error: `luau` binary not found (set LUAU_BIN or put `luau` on PATH).")


def to_luau_long_string(text: str) -> str:
    eq_count = 4
    while f"]{ '=' * eq_count }]" in text or text.endswith("]"):
        if f"]{ '=' * eq_count }]" not in text and not text.endswith("]"):
            break
        eq_count += 1
        if eq_count > 16:
            break
    eq = "=" * eq_count
    return f"[{eq}[\n{text}]{eq}]"


def build_bundle(spec_path: Path, lib_src: str, ex_src: str) -> str:
    json_code = MOCK_JSON.read_text(encoding="utf-8")
    roblox_code = MOCK_ROBLOX.read_text(encoding="utf-8")
    spec_code = spec_path.read_text(encoding="utf-8")

    return (
        "local JSON = (function()\n"
        f"{json_code}\n"
        "end)()\n\n"
        "local Mock = (function()\n"
        f"{roblox_code}\n"
        "end)()\n\n"
        f"Mock.librarySource = {to_luau_long_string(lib_src)}\n"
        f"Mock.examplesSource = {to_luau_long_string(ex_src)}\n\n"
        "local Test = {}\n"
        "Test.passed = 0\n"
        "Test.failed = 0\n"
        "function Test.case(name, fn)\n"
        "    Mock.reset()\n"
        "    local ok, err = xpcall(fn, debug.traceback)\n"
        "    if ok and #Mock.unhandledErrors > 0 then\n"
        "        ok = false\n"
        "        err = 'Unhandled async error: ' .. tostring(Mock.unhandledErrors[1])\n"
        "    end\n"
        "    if ok then\n"
        "        Test.passed = Test.passed + 1\n"
        "        Mock.nativePrint('  [PASS] ' .. name)\n"
        "    else\n"
        "        Test.failed = Test.failed + 1\n"
        "        Mock.nativePrint('  [FAIL] ' .. name .. '\\n' .. tostring(err))\n"
        "    end\n"
        "end\n"
        "function Test.eq(actual, expected, msg)\n"
        "    if actual ~= expected then\n"
        "        error((msg and (msg .. ': ') or '') .. 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual), 2)\n"
        "    end\n"
        "end\n"
        "function Test.truthy(val, msg)\n"
        "    if not val then\n"
        "        error(msg or ('expected truthy value, got ' .. tostring(val)), 2)\n"
        "    end\n"
        "end\n"
        "getfenv(0).Test = Test\n\n"
        "-- SPEC START: " + spec_path.name + "\n"
        "local specOk, specErr = xpcall(function()\n"
        f"{spec_code}\n"
        "end, debug.traceback)\n"
        "if not specOk then\n"
        "    Test.failed = Test.failed + 1\n"
        "    Mock.nativePrint('  [SPEC ERROR] ' .. tostring(specErr))\n"
        "end\n"
        "if Test.failed > 0 then\n"
        "    error(string.format('%d test(s) failed in %s', Test.failed, "
        + repr(spec_path.name)
        + "))\n"
        "end\n"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Run headless Luau specs for YanzHub-Library.")
    parser.add_argument("filter", nargs="?", default="", help="Substring filter on spec filename")
    args = parser.parse_args()

    luau_bin = find_luau()
    lib_src = LIBRARY_PATH.read_text(encoding="utf-8")
    ex_src = EXAMPLES_PATH.read_text(encoding="utf-8")

    specs = sorted(SPECS_DIR.glob("*_spec.luau"))
    if args.filter:
        specs = [s for s in specs if args.filter in s.name]

    if not specs:
        print("No matching spec files found in tests/specs/.")
        return 1

    total_specs = len(specs)
    failed_specs: list[str] = []

    with tempfile.TemporaryDirectory() as tmpdir:
        for spec in specs:
            print(f"==> {spec.name}")
            bundle_code = build_bundle(spec, lib_src, ex_src)
            bundle_file = Path(tmpdir) / f"bundle_{spec.stem}.luau"
            bundle_file.write_text(bundle_code, encoding="utf-8")

            proc = subprocess.run(
                [luau_bin, str(bundle_file)],
                capture_output=True,
                text=True,
            )
            if proc.stdout:
                print(proc.stdout, end="")
            if proc.returncode != 0:
                if proc.stderr:
                    print(proc.stderr, end="", file=sys.stderr)
                failed_specs.append(spec.name)

    print("-" * 52)
    if failed_specs:
        print(f"FAILED: {len(failed_specs)}/{total_specs} spec file(s): {', '.join(failed_specs)}")
        return 1
    print(f"ALL PASSED: {total_specs}/{total_specs} spec file(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
