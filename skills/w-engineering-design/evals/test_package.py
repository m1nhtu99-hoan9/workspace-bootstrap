#!/usr/bin/env python3
"""The package must stand alone and stay anonymous, so it can be published.

Checks every text file the skill ships, except run records and the changelog: no local file paths, no personal
names, no session or run identifiers, no workplace or project names. Links must be public https URLs.
Run: python3 -I evals/test_package.py   (standard library only)
"""

from __future__ import annotations

import re
import os
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# Graded run records belong to whoever ran them; skip any that are dropped in locally.
SKIP = {"test_package.py", ".private-terms"}
SKIP_PREFIX = ("eval_raw", "grading", "grades", "benchmark")

PRIVATE = [
    r"/Users/", r"/home/", r"~/", r"[A-Za-z]:\\\\",                    # local paths
    r"\bsession [0-9a-f]{6,}\b", r"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}\b",  # session and run ids
    r"[\w.+-]+@[A-Za-z][\w-]*(?:\.[\w-]+)*\.[A-Za-z]{2,}\b",                                     # email addresses
]
# Names of people, employers and projects stay out of the package itself: list them, one regex per line, in the
# workspace denylist, read from $THOMAS_WS_DENYLIST, else
# ~/.config/thomas-workspace/denylist.txt. If that file is absent, the privacy check is skipped with a warning.
LOCAL = Path(os.environ.get("THOMAS_WS_DENYLIST", Path.home() / ".config/thomas-workspace/denylist.txt"))
if LOCAL.is_file():
    PRIVATE += [line.strip() for line in LOCAL.read_text(encoding="utf-8").splitlines()
                if line.strip() and not line.startswith("#")]
else:
    print(f"warning: no denylist at {LOCAL}; privacy term check skipped", file=sys.stderr)


def shipped() -> dict[str, str]:
    out = {}
    for path in sorted(ROOT.rglob("*")):
        if not path.is_file() or (path.suffix not in (".md", ".py", ".jsonl", ".json")
                                  and path.name != ".gitignore"):
            continue
        if path.name in SKIP or path.name.startswith(SKIP_PREFIX) or "__pycache__" in path.parts:
            continue
        out[str(path.relative_to(ROOT))] = path.read_text(encoding="utf-8")
    return out


class TestPackage(unittest.TestCase):
    def test_no_private_or_identifying_terms(self) -> None:
        for name, text in shipped().items():
            with self.subTest(file=name):
                found = [m.group(0) for p in PRIVATE for m in re.finditer(p, text, re.I)]
                self.assertEqual(found, [])

    def test_links_are_public_https(self) -> None:
        for name, text in shipped().items():
            with self.subTest(file=name):
                self.assertEqual(re.findall(r"\bhttp://\S+|file://\S+", text), [])

    def test_every_reference_named_in_skill_exists(self) -> None:
        skill = (ROOT / "SKILL.md").read_text(encoding="utf-8")
        for ref in sorted(set(re.findall(r"references/[\w.-]+\.md", skill))):
            with self.subTest(ref=ref):
                self.assertTrue((ROOT / ref).is_file())

    def test_skill_is_short(self) -> None:
        self.assertLess(len((ROOT / "SKILL.md").read_text(encoding="utf-8").splitlines()), 200)


if __name__ == "__main__":
    unittest.main(verbosity=1)
