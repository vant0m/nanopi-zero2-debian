#!/usr/bin/env python3
"""Check the relative links and images in the repository's Markdown files.

Usage: scripts/check-links.py

Every [text](path), [ref]: path and src="path" that is not a URL or an anchor
must point to a file or directory of the repository. Anchors (#...) are not
checked. Exits 1 and lists the broken links if there are any.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
# Build trees and outputs (build/, build-b/, out/, out-b/, as in .gitignore).
SKIP = re.compile(r"\.git|(build|out)(-.*)?")
PATTERNS = [
    re.compile(r"\]\(([^)\s]+)\)"),  # [text](path)
    re.compile(r"^\[[^\]]+\]:\s+(\S+)", re.M),  # [ref]: path
    re.compile(r'src="([^"]+)"'),  # <img src="path">
]


def links(text):
    for pattern in PATTERNS:
        yield from pattern.findall(text)


def main():
    broken = []
    files = [
        p
        for p in ROOT.rglob("*.md")
        if not any(SKIP.fullmatch(part) for part in p.relative_to(ROOT).parts)
    ]
    for md in sorted(files):
        for link in links(md.read_text(encoding="utf-8")):
            if re.match(r"^[a-z][a-z0-9+.-]*:", link) or link.startswith("#"):
                continue
            target = (md.parent / link.split("#")[0]).resolve()
            if not target.exists():
                broken.append(f"{md.relative_to(ROOT)}: {link}")
    for line in broken:
        print(f"broken link: {line}")
    print(f"{len(files)} Markdown files checked, {len(broken)} broken links")
    return 1 if broken else 0


if __name__ == "__main__":
    sys.exit(main())
