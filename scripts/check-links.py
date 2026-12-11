#!/usr/bin/env python3
"""Check relative Markdown links resolve. Skips URLs, anchors and code fences."""
from __future__ import annotations

import re
import sys
from pathlib import Path

LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
IGNORE_PREFIXES = ("http://", "https://", "mailto:", "tel:", "#")


def markdown_files(root: Path):
    for path in root.rglob("*.md"):
        parts = set(path.parts)
        if parts & {".git", "node_modules", ".venv", "target"}:
            continue
        if ".agents" in path.parts:
            continue  # installed and custom skills keep their own links
        if path.relative_to(root).parts[:3] == ("tools", "last30days", "upstream"):
            continue  # the pinned upstream copy keeps its own links
        yield path


def missing_links(root: Path) -> list[str]:
    bad: list[str] = []
    for path in markdown_files(root):
        text = path.read_text(encoding="utf-8", errors="replace")
        text = re.sub(r"```.*?```", "", text, flags=re.S)
        for target in LINK.findall(text):
            if target.startswith(IGNORE_PREFIXES) or "{{" in target:
                continue
            clean = target.split("#", 1)[0]
            if not clean:
                continue
            resolved = (path.parent / clean).resolve()
            if not resolved.exists():
                bad.append(f"{path.relative_to(root)} -> {target}")
    return bad


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    bad = missing_links(root)
    if bad:
        print("broken relative links:")
        for line in bad:
            print(f"  {line}")
        return 1
    print("relative links resolve")
    return 0


if __name__ == "__main__":
    sys.exit(main())
