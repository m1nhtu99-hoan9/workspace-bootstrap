#!/usr/bin/env python3
"""Mechanical checks for one rendered HTML view. Run before any human or LLM grading.

These checks catch failures a script can see: a status word with no check beside it, a link dressed as a tab,
a fake button with no keyboard path, and colours that bypass the page's tokens. They do not judge whether the
view helps a decision; that stays with the graded suite in cases.jsonl.

Usage: python3 -I evals/lint_view.py FILE.html [FILE.html ...]
Exit status: 0 no FAIL, 1 any FAIL, 2 usage error. Standard library only.
"""

from __future__ import annotations

import re
import sys
from html.parser import HTMLParser
from pathlib import Path

STATUS = re.compile(r"(?i)\b(?:verified|tested|accessible|WCAG 2\.\d AA|AA compliant|proven|root cause|works now)\b")
EVIDENCE = re.compile(r"(?i)\bnot run\b|\bran\b|\brun\b|\bchecked\b|\bmeasured\b|\b\d+(?:\.\d+)?:1\b|\bexit \d|"
                      r"\b\d+ (?:passed|failed)\b|\bscreenshot\b|\bobserved\b|\binferred\b")


class Scan(HTMLParser):
    """Collect visible text blocks, tag facts and script/style bodies in one pass."""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.blocks: list[str] = []
        self.tags: list[tuple[str, dict[str, str]]] = []
        self.script = ""
        self.style = ""
        self._mode: str | None = None

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        self.tags.append((tag, {k: v or "" for k, v in attrs}))
        if tag in ("script", "style"):
            self._mode = tag
        elif tag in ("p", "li", "h1", "h2", "h3", "h4", "td", "dd", "figcaption", "div", "section"):
            self.blocks.append("")

    def handle_endtag(self, tag: str) -> None:
        if tag in ("script", "style"):
            self._mode = None

    def handle_data(self, data: str) -> None:
        if self._mode == "script":
            self.script += data
        elif self._mode == "style":
            self.style += data
        elif self.blocks:
            self.blocks[-1] += data
        else:
            self.blocks.append(data)


def lint(html: str) -> list[tuple[str, str, str]]:
    s = Scan()
    s.feed(html)
    out: list[tuple[str, str, str]] = []

    def add(status: str, name: str, detail: str) -> None:
        out.append((status, name, detail))

    claims = [b.strip()[:90] for b in s.blocks if STATUS.search(b) and not EVIDENCE.search(b)]
    add("FAIL" if claims else "PASS", "status word has a check beside it", " | ".join(claims[:3]))

    fake_tabs = [a.get("href", "") for t, a in s.tags if t == "a" and a.get("role") == "tab"
                 and a.get("href", "").startswith("#")]
    add("FAIL" if fake_tabs else "PASS", "no in-page link dressed as a tab", ", ".join(fake_tabs[:5]))

    pseudo = [t for t, a in s.tags if a.get("role") == "button" and t not in ("button", "input", "summary")]
    has_key = re.search(r"""addEventListener\(\s*['"]key(?:down|up)['"]|onkey(?:down|up)""", s.script + html)
    add("FAIL" if pseudo and not has_key else "PASS", "role=button elements have a keyboard handler",
        f"{len(pseudo)} element(s), no key handler" if pseudo and not has_key else "")

    no_focus = [t for t, a in s.tags if a.get("role") == "button" and t not in ("button",) and "tabindex" not in a]
    add("FAIL" if no_focus else "PASS", "role=button elements are focusable", f"{len(no_focus)} without tabindex")

    # Every block whose selector names :root is a token block, including theme variants such as
    # :root[data-theme="dark"] and :root:not(...) inside a media query.
    token_blocks = re.findall(r"(:root[^{}]*)\{([^{}]*)\}", s.style)
    outside = re.sub(r":root[^{}]*\{[^{}]*\}", "", s.style)
    raw_hex = sorted(set(re.findall(r"#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b", outside)))
    if token_blocks:
        add("WARN" if raw_hex else "PASS", "colours come from :root tokens", ", ".join(raw_hex[:6]))
    else:
        add("WARN", "colours come from :root tokens", "no :root token block")

    # Invariant: lightweight. A heuristic: a framework script or a heavy page needs a stated reason.
    frameworks = sorted({m.group(1) for m in re.finditer(
        r"""<script[^>]+src=["'][^"']*\b(react|vue|angular|svelte|preact|solid-js)\b""", html, re.I)})
    size_kb = len(html.encode("utf-8")) // 1024
    heavy = frameworks or size_kb > 500
    add("WARN" if heavy else "PASS", "lightweight: no framework, under 500 KB",
        (", ".join(frameworks) + f" {size_kb} KB").strip() if heavy else f"{size_kb} KB")

    # Invariant: composable. The view spec travels with the file, so the next maintainer can rebuild it.
    add("PASS" if re.search(r"VIEW SPEC", html) else "WARN", "view spec saved with the view",
        "" if re.search(r"VIEW SPEC", html) else "add the spec as an HTML comment or a sibling file")

    weak = gradient_text_contrast(s.style, token_blocks)
    add("FAIL" if weak else "PASS", "text over a gradient passes 4.5:1 at every stop", " | ".join(weak[:3]))

    return out


def _luminance(hex_: str) -> float:
    h = hex_.lstrip("#")
    h = "".join(c * 2 for c in h) if len(h) == 3 else h
    rgb = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb]
    return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]


def contrast(a: str, b: str) -> float:
    hi, lo = sorted((_luminance(a), _luminance(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def gradient_text_contrast(style: str, token_blocks: list[tuple[str, str]]) -> list[str]:
    """For each rule that sets both a text colour and a gradient background, check the colour against every stop.

    Only the default theme is resolved (the plain `:root` block). Colours that are not hex or a var() of a hex
    token are skipped, so a PASS here is not a full contrast audit; check other themes and states by hand.
    """
    tokens: dict[str, str] = {}
    for selector, body in token_blocks:
        if selector.strip() == ":root":
            tokens.update(dict(re.findall(r"(--[\w-]+)\s*:\s*(#[0-9a-fA-F]{3,6})\b", body)))

    def resolve(value: str) -> str | None:
        value = value.strip()
        ref = re.fullmatch(r"var\((--[\w-]+)(?:,[^)]*)?\)", value)
        value = tokens.get(ref.group(1), "") if ref else value
        return value if re.fullmatch(r"#[0-9a-fA-F]{3}|#[0-9a-fA-F]{6}", value) else None

    weak = []
    body_rules = re.sub(r":root[^{}]*\{[^{}]*\}", "", style)
    for selector, body in re.findall(r"([^{}]+)\{([^{}]*)\}", body_rules):
        grad = re.search(r"background(?:-image)?\s*:[^;]*?(linear|radial|conic)-gradient\((.*?)\)\s*(?:;|$)", body, re.S)
        ink = re.search(r"(?<![-\w])color\s*:\s*([^;]+)", body)
        if not (grad and ink and resolve(ink.group(1))):
            continue
        fg = resolve(ink.group(1)) or ""
        stops = [resolve(m) for m in re.findall(r"var\(--[\w-]+\)|#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b", grad.group(2))]
        low = [(st, contrast(fg, st)) for st in stops if st]
        bad = [f"{st} {ratio:.2f}:1" for st, ratio in low if ratio < 4.5]
        if bad:
            weak.append(f"{selector.strip()[:40]}: {fg} on " + ", ".join(bad))
    return weak


def main(argv: list[str]) -> int:
    if not argv or any(a in ("-h", "--help") for a in argv):
        print((__doc__ or "").strip())
        return 2
    worst = 0
    for name in argv:
        path = Path(name)
        if not path.is_file():
            print(f"error: no such file: {name}. Pass the path to a rendered .html view.", file=sys.stderr)
            return 2
        print(f"== {path}")
        for status, check, detail in lint(path.read_text(encoding="utf-8", errors="replace")):
            print(f"{status}  {check}" + (f"  {detail}" if detail else ""))
            worst = max(worst, status == "FAIL")
    return worst


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
