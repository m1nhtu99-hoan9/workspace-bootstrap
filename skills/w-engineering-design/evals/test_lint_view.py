#!/usr/bin/env python3
"""Pin lint_view.py to small fixtures: each check fires on its failure and stays quiet on the fix.

Run: python3 -I evals/test_lint_view.py   (standard library only)
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from lint_view import lint  # noqa: E402

TOKENS = "<style>:root{--ink:#0E0B10}</style>"


def status(html: str, check: str) -> str:
    return next(s for s, name, _ in lint(html) if name == check)


class TestLintView(unittest.TestCase):
    def test_status_word_needs_a_check(self) -> None:
        check = "status word has a check beside it"
        self.assertEqual(status(TOKENS + "<p>Accessible and verified.</p>", check), "FAIL")
        self.assertEqual(status(TOKENS + "<p>Keyboard path checked by hand; screen reader not run.</p>", check), "PASS")

    def test_in_page_link_is_not_a_tab(self) -> None:
        check = "no in-page link dressed as a tab"
        self.assertEqual(status(TOKENS + '<a role="tab" href="#runs">Runs</a>', check), "FAIL")
        self.assertEqual(status(TOKENS + '<a href="#runs">Jump to runs</a>', check), "PASS")

    def test_fake_button_needs_keyboard(self) -> None:
        check = "role=button elements have a keyboard handler"
        bare = TOKENS + '<div role="button" tabindex="0">Toggle</div><script>x.onclick=f</script>'
        keyed = bare.replace("x.onclick=f", "x.addEventListener('keydown', f)")
        self.assertEqual(status(bare, check), "FAIL")
        self.assertEqual(status(keyed, check), "PASS")

    def test_fake_button_needs_focus(self) -> None:
        check = "role=button elements are focusable"
        self.assertEqual(status(TOKENS + '<div role="button">Toggle</div>', check), "FAIL")
        self.assertEqual(status(TOKENS + '<button>Toggle</button>', check), "PASS")

    def test_colours_outside_tokens_warn(self) -> None:
        check = "colours come from :root tokens"
        self.assertEqual(status(TOKENS + "<style>p{color:var(--ink)}</style>", check), "PASS")
        self.assertEqual(status("<style>:root{--a:#000} p{color:#ff0000}</style>", check), "WARN")

    def test_theme_token_blocks_are_tokens(self) -> None:
        check = "colours come from :root tokens"
        themed = ('<style>:root{--ink:#111111}@media (prefers-color-scheme: dark){:root:not([data-theme="light"])'
                  '{--ink:#eeeeee}}:root[data-theme="dark"]{--ink:#eeeeee}p{color:var(--ink)}</style>')
        self.assertEqual(status(themed, check), "PASS")

    def test_text_over_gradient_checks_every_stop(self) -> None:
        check = "text over a gradient passes 4.5:1 at every stop"
        tokens = "<style>:root{--ink:#0E0B10;--violet:#A78BFA;--plum:#725A90;--lilac:#C4B5FD}"
        bad = tokens + ".b{background:linear-gradient(90deg,var(--violet),var(--plum));color:var(--ink)}</style>"
        good = tokens + ".b{background:linear-gradient(90deg,var(--lilac),var(--violet));color:var(--ink)}</style>"
        self.assertEqual(status(bad, check), "FAIL")
        self.assertEqual(status(good, check), "PASS")

    def test_lightweight_and_spec_warn(self) -> None:
        fw = TOKENS + '<script src="https://unpkg.com/react@18.3.1/umd/react.production.min.js"></script>'
        self.assertEqual(status(fw, "lightweight: no framework, under 500 KB"), "WARN")
        self.assertEqual(status(TOKENS, "lightweight: no framework, under 500 KB"), "PASS")
        self.assertEqual(status(TOKENS, "view spec saved with the view"), "WARN")
        self.assertEqual(status(TOKENS + "<!-- VIEW SPEC\ndecision: x -->", "view spec saved with the view"), "PASS")


if __name__ == "__main__":
    unittest.main(verbosity=1)
