#!/usr/bin/env python3
"""The cheatsheet data against the repository it describes.

Run: python3 -I tools/tests/test_cheatsheet.py   (standard library only)
The typed data lives in apps/dotfiles-cheatsheet/src/data; data.manifest.json is its export for tools without Bun,
and its sourcesHash says whether it is current. Each story quotes the exact words of its source: a Neovim help
topic or a config file. herdr and Ghostty rows quote the binding lines of the two configs and the programs'
own defaults, and each row's key must appear in one of those quotes. lazygit rows name the actions of
`lazygit --config` behind their keys. Where a program is missing the part is skipped with a SKIP: line.
"""
import hashlib, json, os, re, shutil, subprocess, sys, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
APP = ROOT / "apps/dotfiles-cheatsheet"
NVIM = ROOT / "dotfiles/nvim"
FILES = {
    "herdr-mine.toml": ROOT / "dotfiles/herdr/config.toml",
    "ghostty-mine.txt": ROOT / "dotfiles/ghostty/config.ghostty",
}
# Keys as the page writes them, to the words herdr and Ghostty write in a binding line.
TO_PART = {"ctrl": "ctrl", "option": "alt", "command": "super", "shift": "shift", "left": "arrow_left", "-": "minus"}


def manifest() -> dict:
    return json.loads((APP / "data.manifest.json").read_text())


def sources_hash() -> str:
    """The README's recipe: every .ts under src/data, path, NUL, content, NUL, in path order."""
    h = hashlib.sha256()
    for p in sorted(x.relative_to(APP).as_posix() for x in APP.glob("src/data/**/*.ts")):
        h.update(p.encode() + b"\0" + (APP / p).read_bytes() + b"\0")
    return h.hexdigest()


def plain(text: str) -> str:
    """Help text and quotes meet with flexible whitespace and without help markup."""
    return re.sub(r"\s+", " ", re.sub(r"[|*]", "", text))


def squash(text: str) -> str:
    return re.sub(r"\s+", " ", text)


def vimrt() -> Path:
    if rt := os.environ.get("CHECK_VIMRUNTIME"):
        return Path(rt)
    if not shutil.which("nvim"):
        return Path("")
    return Path(subprocess.run(["nvim", "--clean", "--headless", "+lua io.write(vim.env.VIMRUNTIME)", "+qa"],
                                capture_output=True, text=True, check=True).stdout)


def find_bin(names: list[str]) -> str | None:
    for n in names:
        if "/" in n:
            if Path(n).is_file():
                return n
        elif (found := shutil.which(n)):
            return found
    return None


def chord_part(sheet: str, key: str) -> str:
    s = re.sub(r"^<(.+)>$", r"\1", key)
    parts = ([p for p in s[:-1].split("-") if p] + ["-"]) if s.endswith("-") else s.split("-")
    return "+".join("-" if sheet == "ghostty" and p == "-" else TO_PART.get(p.lower(), p) for p in parts).lower()


def binding(sheet: str, keys: str) -> str:
    """The words a herdr or Ghostty config line needs for `keys`, as the old page's check wrote them."""
    first, *rest = keys.split(" ")
    second = rest[0] if rest else ""
    if not second or first != "<Ctrl-b>":
        return chord_part(sheet, first)
    if second == "<Ctrl-b>":
        return 'prefix = "ctrl+b"'
    return "prefix+" + ("shift+" if re.fullmatch(r"[A-Z]", second) else "") + chord_part(sheet, second)


def plain_key(raw: str) -> str:
    k = raw.strip()
    if len(k) > 1 and k[0] == k[-1] and k[0] in "'\"":
        k = k[1:-1]
    k = {"<space>": "Space", "<enter>": "Enter", "<esc>": "Esc"}.get(k, k)
    ctrl = re.match(r"^<c(?:trl)?[-+](.)>$", k)
    return f"<Ctrl-{ctrl.group(1)}>" if ctrl else k


class Manifest(unittest.TestCase):
    def test_sources_hash_is_current(self):
        self.assertEqual(manifest()["sourcesHash"], sources_hash(), "data.manifest.json is stale. Run: bun run manifest")


class NvimStories(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.man = manifest()
        cls.rows, cls.stories = cls.man["sheets"]["nvim"]["rows"], cls.man["sheets"]["nvim"]["stories"]
        cls.rt = vimrt()
        if not cls.rt.name:
            raise unittest.SkipTest("nvim missing")
        cls.tags = {p[0]: p[1] for line in (cls.rt / "doc/tags").read_text().splitlines() if len(p := line.split("\t")) > 1}

    def section(self, topic: str) -> str:
        """The lines of the help file that belong to `topic`, cut where its section ends."""
        doc = self.tags[topic]
        lines = (self.rt / "doc" / doc).read_text().split("\n")
        if doc == f"{topic}.txt":
            return "\n".join(lines)
        start = next(i for i, l in enumerate(lines) if f"*{topic}*" in l.split())
        prev = re.match(r"^(={10,}|-{10,})", lines[start - 1]) if start else None
        ruler = prev.group(0)[:10] if prev else None
        end, seen = start + 1, False
        while end < len(lines):
            line = lines[end]
            tag = re.search(r"(^|\s)\*[^\s*]+\*(\s|$)", line)
            if ruler and (line.startswith(ruler) or line.startswith("==========")):
                break
            if not ruler and tag and seen:
                break
            if not tag and line.strip():
                seen = True
            end += 1
        return "\n".join(lines[start:end])

    def test_story_quotes_stand_in_their_help_topic_or_config_file(self):
        ids, bad = [r["id"] for r in self.rows], []
        self.assertEqual(len(set(ids)), len(ids), "duplicate row id")
        for sid, story in self.stories.items():
            if sid not in ids:
                bad.append(f"{sid}: orphan")
            for other in story.get("see", []):
                if other not in ids:
                    bad.append(f"{sid}: missing {other}")
            for s in story["sources"]:
                if s["kind"] == "check":
                    continue
                if s["kind"] == "help":
                    if s["ref"] not in self.tags:
                        bad.append(f"{sid}: no topic {s['ref']}")
                        continue
                    text = self.section(s["ref"])
                elif s["kind"] == "config":
                    text = (NVIM / s["ref"]).read_text()
                else:
                    continue
                if plain(s["quote"]) not in plain(text):
                    bad.append(f"{sid}: missing quote in {s['ref']}")
        self.assertEqual(bad, [])

    def test_the_page_keeps_a_note_for_a_reader_without_script(self):
        self.assertIn("<noscript>", (APP / "index.html").read_text())


class TerminalKeys(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.man = manifest()
        cls.texts = {name: path.read_text() for name, path in FILES.items()}
        if herdr := find_bin(["herdr"]):
            cls.texts["herdr-default-config.toml"] = subprocess.run([herdr, "--default-config"], capture_output=True, text=True, check=True).stdout
        else:
            print("SKIP: herdr --default-config (herdr missing)")
        ghostty = find_bin(["/Applications/Ghostty.app/Contents/MacOS/ghostty", "ghostty"])
        if ghostty:
            cls.texts["ghostty-default-keys.txt"] = subprocess.run([ghostty, "+list-keybinds", "--default"], capture_output=True, text=True, check=True).stdout
        else:
            print("SKIP: ghostty +list-keybinds (ghostty missing)")

    def test_herdr_and_ghostty_keys_match_the_repository_configs(self):
        bad = []
        for name in ("herdr", "ghostty"):
            sheet = self.man["sheets"][name]
            rows, stories = sheet["rows"], sheet["stories"]
            ids = [r["id"] for r in rows]
            self.assertEqual(len(set(ids)), len(ids), f"{name}: dup id")

            def quotes_in(where: str, sources: list[dict]) -> None:
                for s in sources:
                    if s["kind"] in ("herdrConfig", "ghosttyKeys") and s["ref"] in self.texts:
                        if squash(s["quote"]) not in squash(self.texts[s["ref"]]):
                            bad.append(f"{where}: not in {s['ref']}")

            named = stories.keys() | set(sheet["first"]) | {o for st in stories.values() for o in st.get("see", [])}
            for id_ in named:
                if id_ not in ids:
                    bad.append(f"{name}: missing {id_}")
            quotes_in(f"{name} intro", sheet.get("introSources", []))
            for sid, story in stories.items():
                quotes_in(f"{name} {sid}", story["sources"])
            for row in rows:
                quotes_in(f"{name} {row['id']}", row.get("sources", []))
                want = binding(name, row["keys"])
                if not any(s["kind"] in ("herdrConfig", "ghosttyKeys") and want in s["quote"].lower() for s in row.get("sources", [])):
                    bad.append(f"{name} {row['id']}: missing {want}")
        self.assertEqual(bad, [])


class Lazygit(unittest.TestCase):
    def test_each_key_is_the_key_lazygit_uses_for_that_action(self):
        bin_ = find_bin(["lazygit"])
        if not bin_:
            print("SKIP: lazygit --config (lazygit missing)")
            self.skipTest("lazygit missing")
        # lazygit prints each action with one key, a [list] of keys, or "- key" lines below it.
        keys_of: dict[str, list[str]] = {}
        panel, action = "", ""
        for line in subprocess.run([bin_, "--config"], capture_output=True, text=True, check=True).stdout.split("\nkeybinding:")[1].split("\n"):
            head = re.match(r"^( {4}| {8})(\w+):\s*(.*)$", line)
            if head and len(head.group(1)) == 4:
                panel = head.group(2)
            elif head:
                action = f"{panel}.{head.group(2)}"
                keys_of[action] = [plain_key(k) for k in re.sub(r"^\[|\]$", "", head.group(3)).split(", ") if k]
            elif re.match(r"^ {12}- ", line):
                keys_of[action].append(plain_key(line[14:]))
        for m in re.finditer(r"^ {2}- key: '(.+)'$", (ROOT / "dotfiles/lazygit/config.yml").read_text(), re.M):
            keys_of[f"custom:{m.group(1)}"] = [plain_key(m.group(1))]

        wrong = []
        for row in manifest()["sheets"]["lazygit"]["rows"]:
            if row["group"] == "recipes":
                continue
            if not row.get("binds"):
                wrong.append(f"{row['task']}: names no lazygit action")
                continue
            for name in row["binds"]:
                have = keys_of.get(name, [])
                if not any(k in row["keys"].split(" ") for k in have):
                    wrong.append(f"{row['task']}: the sheet says {row['keys']}, lazygit says {have or 'nothing'}")
        self.assertEqual(wrong, [])


if __name__ == "__main__":
    unittest.main(verbosity=1)
