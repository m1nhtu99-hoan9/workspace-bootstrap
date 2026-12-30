#!/usr/bin/env python3
"""Run every eval case with after_type 'text' through w-thomas-score and check 'expect'.

expect: pass -> exit 0, fail -> exit 1, skip -> exit 2 (w-thomas does not apply).
expect_before (optional) checks the 'before' text the same way when before_type is 'text'.
Cases without 'expect' are smoke-run only (w-thomas-score must not crash).
The package tests assert that no file mentions a private source, that revision history lives only in
CHANGELOG.md, that the skill docs match WThomas.Spec (--check-docs), and that SKILL.md stays under 500 lines.
Run: python3 -I evals/test_score.py   (standard library only)
"""

from __future__ import annotations

import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import unittest

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent
_LOCAL_BIN = HERE / "w-thomas-score"
SCORE_BIN = _LOCAL_BIN if _LOCAL_BIN.is_file() else pathlib.Path(shutil.which("w-thomas-score") or _LOCAL_BIN)
SCORE_SHIM = HERE / "score.py"
CASES = [json.loads(line) for line in (HERE / "cases.jsonl").read_text(encoding="utf-8").splitlines() if line.strip()]
CODE = {"pass": 0, "fail": 1, "skip": 2}

# BEGIN detector terms
PRIVATE_TERMS = [
    r"/workspace", r"/home/", r"\battachments?\b", r"\bjira\b", r"\bconfluence\b",
    r"\bmiro\b", r"\bclients?\b", r"\bemployer\b", r"\binternal\b", r"\benterprise\b",
    r"\bomp\b", r"\bpi agent\b", r"\bmcp\b", r"private notes",
    r"\bsession [0-9a-f]{6,}\b", r"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}\b",
]
_DENYLIST = pathlib.Path(os.environ.get("THOMAS_WS_DENYLIST", pathlib.Path.home() / ".config/thomas-workspace/denylist.txt"))
if _DENYLIST.is_file():
    PRIVATE_TERMS += [
        line.strip() for line in _DENYLIST.read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.startswith("#")
    ]
HISTORY_TERMS = [
    r"\bv0\.", r"removed", r"previously", r"changed", r"used to", r"\bformerly\b", r"\bhe said\b",
    r"from (?:the )?conversation", r"was dropped",
]
NOT_READ = [r"continuous delivery"]
# END detector terms


def run(reader: str, text: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        [str(SCORE_BIN), "--reader", reader, "-"],
        input=text, capture_output=True, text=True, timeout=30,
    )


def package_texts() -> dict[str, str]:
    """Every text file in the package. The detector block in test_score.py is cut out: it must name the terms."""
    out: dict[str, str] = {}
    for path in sorted(ROOT.rglob("*")):
        if not path.is_file() or path.suffix not in (".md", ".py", ".jsonl", ".txt"):
            continue
        text = path.read_text(encoding="utf-8")
        if path.name == "test_score.py":
            text = re.sub(r"# BEGIN detector terms.*?# END detector terms", "", text, flags=re.S)
        out[str(path.relative_to(ROOT))] = text
    return out


def hits(patterns: list[str], text: str) -> list[str]:
    return [m.group(0) for p in patterns for m in re.finditer(p, text, re.I)]


class TestCases(unittest.TestCase):
    def test_cases(self) -> None:
        for case in CASES:
            if case.get("after_type") != "text":
                continue
            targets = [("after", case.get("expect"))]
            if case.get("before_type", "text") == "text" and "expect_before" in case:
                targets.append(("before", case["expect_before"]))
            for field, expect in targets:
                with self.subTest(id=case["id"], field=field):
                    proc = run(case["reader"], case[field])
                    self.assertNotIn("Traceback", proc.stderr)
                    if expect is None:
                        self.assertIn(proc.returncode, (0, 1))
                    else:
                        self.assertEqual(proc.returncode, CODE[expect], f"\n{proc.stdout}")
                    rule = case.get("rule")
                    if rule and field == "before":
                        status = case.get("rule_status", "FAIL")
                        self.assertRegex(proc.stdout, rf"(?m)^{status}  .*\[{rule}\]", f"\n{proc.stdout}")
                    if rule and field == "after":
                        self.assertNotRegex(proc.stdout, rf"(?m)^(FAIL|WARN)  .*\[{rule}\]", f"\n{proc.stdout}")

    def test_case_format(self) -> None:
        required = {"id", "reader", "source", "before", "after", "check", "after_type"}
        ids = [c["id"] for c in CASES]
        self.assertEqual(len(ids), len(set(ids)), "duplicate ids")
        for case in CASES:
            with self.subTest(id=case["id"]):
                self.assertTrue(required <= case.keys())
                self.assertIn(case["reader"], "ABCDE")

    def test_every_hohpe_move_has_a_case(self) -> None:
        ids = {c["id"] for c in CASES}
        sources = " ".join(c["source"] for c in CASES)
        skill = (ROOT / "SKILL.md").read_text(encoding="utf-8")
        moves = sorted(set(re.findall(r"^\| (H\d+) \|", skill, re.M)), key=lambda m: int(m[1:]))
        self.assertGreaterEqual(len(moves), 16)
        for move in moves:
            with self.subTest(move=move):
                self.assertTrue(move.lower() in ids or re.search(rf"\b{move}\b", sources), move)

    def test_cli_usage_errors(self) -> None:
        bad = subprocess.run([str(SCORE_BIN), "--reader", "Z", "-"], input="x", capture_output=True, text=True)
        self.assertEqual(bad.returncode, 2)
        missing = subprocess.run([str(SCORE_BIN), "--reader", "D", "/nonexistent/file"], capture_output=True, text=True)
        self.assertEqual(missing.returncode, 2)

    def test_score_py_shim_delegates(self) -> None:
        ver = subprocess.run([sys.executable, "-I", str(SCORE_SHIM), "--version"], capture_output=True, text=True)
        self.assertEqual(ver.returncode, 0, ver.stderr)
        self.assertIn("2.1.1rc1", ver.stdout)
        fail = subprocess.run(
            [sys.executable, "-I", str(SCORE_SHIM), "--reader", "D", "-"],
            input="We leverage the cache for every run.",
            capture_output=True, text=True,
        )
        self.assertEqual(fail.returncode, 1, fail.stdout)

    def test_check_docs_passes(self) -> None:
        proc = subprocess.run([str(SCORE_BIN), "--check-docs", str(ROOT)], capture_output=True, text=True)
        self.assertEqual(proc.returncode, 0, f"{proc.stdout}\n{proc.stderr}")

    def test_list_items_are_scored(self) -> None:
        proc = run("D", "Intro sentence for the list that follows here.\n- We leverage the cache for every run.\n")
        self.assertEqual(proc.returncode, 1, proc.stdout)

    def test_code_comments_are_scored_for_reader_c(self) -> None:
        proc = run("C", "# This utilizes a robust lock so a second run waits.")
        self.assertEqual(proc.returncode, 1, proc.stdout)


class TestSoftChecksForReaderB(unittest.TestCase):
    """E3 reweighting: rhythm/AS8/AS27/article-rate advisory for B, FAIL elsewhere; grocery first-person only."""

    B_TEXT = "The scorer ran. It kept the failing cases. Thomas read the report and fixed the warm checks."

    def _status(self, stdout: str, name: str) -> str:
        m = re.search(rf"(?m)^(PASS|WARN|FAIL)  {re.escape(name)}", stdout)
        self.assertIsNotNone(m, f"\n{stdout}")
        return m.group(1)

    def test_em_dash_warns_for_b_but_fails_for_d(self) -> None:
        text = self.B_TEXT + " Text goes here — with a dash inside.\n"
        self.assertEqual(self._status(run("B", text).stdout, "no em dashes [AS8]"), "WARN")
        self.assertEqual(self._status(run("D", text).stdout, "no em dashes [AS8]"), "FAIL")

    def test_article_rate_warns_for_b_but_fails_for_d(self) -> None:
        text = ("Fix small artefact. Sync renderer. Restore plain English title. "
                "Every spare byte costs Thomas time later, so trim before publish. "
                "Trust observed output alone; repeated checks prove nothing.")
        self.assertEqual(self._status(run("B", text).stdout,
                                      "complete sentences: article rate >= 2.5% (caveman register is thomas-journal and agent-brief only) [AS14]"),
                         "WARN")
        # ...and still FAILs for reader D (same text, longer sentences for comparison).
        self.assertEqual(self._status(run("D", text).stdout,
                                      "complete sentences: article rate >= 2.5% (caveman register is thomas-journal and agent-brief only) [AS14]"),
                         "FAIL")

    def test_grocery_needs_first_person(self) -> None:
        quiet = run("D", "Intro sentence for the list that follows here.\n- read keywords deep inside briefs.\n")
        self.assertEqual(self._status(quiet.stdout, "no grocery list of actions"), "PASS")
        for bullet in ("- I ran the tests without samples.", "* I checked the ledger without samples."):
            proc = run("D", f"Intro sentence for the list that follows here.\n{bullet}\n")
            self.assertEqual(proc.returncode, 1, proc.stdout)
            self.assertRegex(proc.stdout, r"(?m)^FAIL  no grocery list of actions")


class TestAntiSlop(unittest.TestCase):
    RULESET = ROOT / "references" / "anti-slop.md"

    def test_every_ruleset_rule_has_a_case(self) -> None:
        text = self.RULESET.read_text(encoding="utf-8")
        ids = sorted(set(re.findall(r"^### (AS\d+)\b", text, re.M)), key=lambda r: int(r[2:]))
        self.assertGreaterEqual(len(ids), 30)
        covered = {c.get("rule") for c in CASES}
        for rule in ids:
            with self.subTest(rule=rule):
                self.assertIn(rule, covered)

    def test_self_sufficient(self) -> None:
        """No file depends on another editing skill. Public sources may be cited in the rule set's Sources."""
        for name, text in package_texts().items():
            if name == "CHANGELOG.md":
                continue
            if name == "references/anti-slop.md":
                text = text.split("\n## Sources", 1)[0]
            with self.subTest(file=name):
                self.assertEqual(hits([r"\bhumani[sz]er\b", r"\bunslop\b"], text), [])


class TestPackage(unittest.TestCase):
    def test_no_private_mentions_anywhere(self) -> None:
        for name, text in package_texts().items():
            with self.subTest(file=name):
                self.assertEqual(hits(PRIVATE_TERMS, text), [])

    def test_history_only_in_changelog(self) -> None:
        for name, text in package_texts().items():
            if name == "CHANGELOG.md":
                continue
            with self.subTest(file=name):
                self.assertEqual(hits(HISTORY_TERMS, text), [])

    def test_no_book_claimed_as_read_that_was_not(self) -> None:
        for name, text in package_texts().items():
            with self.subTest(file=name):
                self.assertEqual(hits(NOT_READ, text), [])

    def test_changelog_exists_and_skill_is_short(self) -> None:
        self.assertTrue((ROOT / "CHANGELOG.md").is_file())
        self.assertLess(len((ROOT / "SKILL.md").read_text(encoding="utf-8").splitlines()), 500)
        self.assertFalse(list(ROOT.rglob("*.diff")), "no diff files")


if __name__ == "__main__":
    unittest.main(verbosity=2)
