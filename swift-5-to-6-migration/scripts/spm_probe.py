#!/usr/bin/env python3
from __future__ import annotations

import re
import sys
from pathlib import Path

TOOLS_RE = re.compile(r"^\s*//\s*swift-tools-version:\s*([0-9]+(?:\.[0-9]+)*)\s*$")

def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: spm_probe.py /path/to/package-or-Package.swift", file=sys.stderr)
        return 2

    p = Path(sys.argv[1])
    pkg = p if p.name == "Package.swift" else (p / "Package.swift")
    if not pkg.exists():
        print(f"ERROR: Package.swift not found at {pkg}", file=sys.stderr)
        return 2

    text = pkg.read_text(encoding="utf-8", errors="replace").splitlines()

    tools_version: str | None = None
    for line in text[:20]:
        m = TOOLS_RE.match(line)
        if m:
            tools_version = m.group(1)
            break

    body = "\n".join(text)

    def count(pattern: str) -> int:
        return len(re.findall(pattern, body))

    print(f"Package: {pkg}")
    print(f"swift-tools-version: {tools_version or 'UNKNOWN'}")
    print()

    # Heuristic signals
    print("== Heuristic signals (grep-like) ==")
    signals = {
        "swiftLanguageMode(.v5) / .v6 occurrences": count(r"swiftLanguageMode\s*\("),
        "swiftLanguageModes occurrences": count(r"swiftLanguageModes\s*:"),
        "enableUpcomingFeature(...) occurrences": count(r"enableUpcomingFeature\s*\("),
        "enableExperimentalFeature(...) occurrences": count(r"enableExperimentalFeature\s*\("),
        "defaultIsolation(...) occurrences": count(r"defaultIsolation\s*\("),
        "unsafeFlags(...) occurrences": count(r"unsafeFlags\s*\("),
    }
    for k, v in signals.items():
        print(f"- {k}: {v}")

    print()
    print("== Notes ==")
    if tools_version:
        major = int(tools_version.split(".")[0])
        if major >= 6:
            print("- tools-version >= 6.0: the package likely compiles in Swift 6 language mode by default unless you opt targets out.")
        elif major == 5:
            print("- tools-version 5.x: you can enable upcoming features per-target while remaining in Swift 5 language mode.")
    print("- Treat this script as an audit aid; confirm effective language mode via your build logs/toolchain.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
