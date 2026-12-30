#!/usr/bin/env python3
"""Compatibility launcher for the Lean 4 w-thomas-score binary.

Preserves callers that invoke ``python3 -I evals/score.py --reader ...`` by delegating
all arguments directly to ``w-thomas-score``. See README.md for fresh-machine setup.
"""

from __future__ import annotations

import os
import pathlib
import shutil
import sys


def _find_binary() -> str | None:
    here = pathlib.Path(__file__).resolve().parent
    candidates = [
        here / "w-thomas-score",
        shutil.which("w-thomas-score"),
        pathlib.Path.home() / ".local" / "bin" / "w-thomas-score",
    ]
    for candidate in candidates:
        if not candidate:
            continue
        path = pathlib.Path(candidate)
        if path.is_file() and os.access(path, os.X_OK):
            return str(path)
    return None


def main(argv: list[str]) -> int:
    binary = _find_binary()
    if not binary:
        print(
            "error: w-thomas-score binary not found. Run `lake build` in scorer/w-thomas-lean in this repo "
            "and link ~/.local/bin/w-thomas-score (see README.md).",
            file=sys.stderr,
        )
        return 2
    os.execv(binary, [binary, *argv])
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
