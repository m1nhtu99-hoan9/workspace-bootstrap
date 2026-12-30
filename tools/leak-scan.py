#!/usr/bin/env python3
"""Fail when a tracked or staged file contains a term from a private denylist.

The denylist lives outside this repository, so the words it hunts are never published:
  $THOMAS_WS_DENYLIST, else ~/.config/thomas-workspace/denylist.txt
One case-insensitive Python regex per line; `#` starts a comment; wrap a term in `(?-i:...)` to make it
case-sensitive. The default list is optional: without it the scan warns, checks nothing and exits 0, because files are
vetted before they reach this machine. A list named in $THOMAS_WS_DENYLIST must exist.

Usage:
  tools/leak-scan.py              scan every file git tracks or would add
  tools/leak-scan.py --staged     scan only staged content (the pre-commit hook)
  tools/leak-scan.py PATH...      scan the given files
Exit 0: clean, or not scanned (see the warning). Exit 1: hits found (each printed as path:line: term).
Exit 2: $THOMAS_WS_DENYLIST names a missing file.
"""
import os, re, subprocess, sys
from pathlib import Path

def load_denylist() -> list[re.Pattern]:
    path = Path(os.environ.get("THOMAS_WS_DENYLIST", Path.home() / ".config/thomas-workspace/denylist.txt"))
    if not path.is_file():
        if "THOMAS_WS_DENYLIST" in os.environ:
            print(f"leak-scan: $THOMAS_WS_DENYLIST names a missing file: {path}", file=sys.stderr)
            sys.exit(2)
        print(f"leak-scan: NOT SCANNED, no denylist at {path}. Relying on vetting before files arrive.", file=sys.stderr)
        sys.exit(0)
    lines = [l.strip() for l in path.read_text().splitlines()]
    return [re.compile(l, re.I) for l in lines if l and not l.startswith("#")]

def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout

def targets(argv: list[str]) -> list[tuple[str, str]]:
    if argv and argv[0] == "--staged":
        names = git("diff", "--cached", "--name-only", "--diff-filter=ACMR").split("\n")
        return [(n, git("show", f":{n}")) for n in names if n]
    names = argv or git("ls-files", "--cached", "--others", "--exclude-standard").split("\n")
    out = []
    for n in filter(None, names):
        try:
            out.append((n, Path(n).read_text(errors="ignore")))
        except (IsADirectoryError, FileNotFoundError):
            continue
    return out

def main() -> int:
    rules = load_denylist()
    hits = 0
    for name, text in targets(sys.argv[1:]):
        for lineno, line in enumerate(text.splitlines(), 1):
            for rule in rules:
                m = rule.search(line)
                if m:
                    hits += 1
                    print(f"{name}:{lineno}: {m.group(0)!r}")
    if hits:
        print(f"leak-scan: {hits} hit(s). Rewrite them generically, or move the file out of the repo.", file=sys.stderr)
    return 1 if hits else 0

if __name__ == "__main__":
    sys.exit(main())
