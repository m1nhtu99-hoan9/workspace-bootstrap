#!/usr/bin/env python3
"""Run the regression suite locally and in CI with the same isolated environment.

Usage:
  tools/check.py [--fast] [--only static|sync|hooks|dotfiles|nvim|nvim:<area>|cheatsheet|luals|leak|bombadil]
  tools/check.py [--fast] --affected [--base REV]
"""
from __future__ import annotations

import argparse, concurrent.futures, json, os, platform, re, shutil, signal, subprocess, sys, tempfile, time, tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NVIM = ROOT / "dotfiles/nvim"
sys.path.insert(0, str(ROOT / "tools/tests"))
from test_cheatsheet import sources_hash  # one freshness recipe, shared with the cheatsheet suite
CP = "-cR" if platform.system() == "Darwin" else "-a"
SUITES = ("static", "sync", "hooks", "dotfiles", "nvim", "cheatsheet", "luals", "leak")
OPT_IN_SUITES = ("bombadil",)
ALL_SUITES = SUITES + OPT_IN_SUITES
BOMBADIL_UNIT_SECONDS = {"s": 1, "m": 60, "h": 3600, "d": 86400}

FULL_TRIGGER_GLOBS = (
    "tools/check.py",
    "tools/tests/test_cheatsheet.py",
    "mise.toml",
    ".miserc.toml",
    ".github/workflows/checks.yml",
)

SUITE_GLOBS: dict[str, tuple[str, ...]] = {
    "static": ("**/*.md", "dotfiles/nvim/**"),
    "sync": ("dotfiles/**", "tools/dotfiles-sync.py", "tools/tests/test_dotfiles_sync.py"),
    "hooks": (
        ".githooks/**",
        "tools/tests/test_hooks.py",
        "tools/leak-scan.py",
        ".gitleaks.toml",
        "tools/install.sh",
        "tools/dotfiles-sync.py",
        "tests/secret_cases.json",
        "dotfiles/**",
    ),
    "dotfiles": ("dotfiles/**",),
    "nvim": (
        "dotfiles/nvim/**",
        "tests/nvim/**",
        "scripts/minitest.lua",
        "apps/dotfiles-cheatsheet/data.manifest.json",
        "apps/dotfiles-cheatsheet/src/data/**",
    ),
    "cheatsheet": (
        "apps/dotfiles-cheatsheet/index.html",
        "apps/dotfiles-cheatsheet/data.manifest.json",
        "apps/dotfiles-cheatsheet/src/data/**",
        "dotfiles/**",
    ),
    "luals": ("dotfiles/nvim/**",),
    "leak": ("**",),
}


def glob_match(path: str, pattern: str) -> bool:
    """Match a POSIX path against a glob supporting *, ?, and ** across Python 3.11+."""
    out = [r"\A"]
    i, n = 0, len(pattern)
    while i < n:
        if pattern[i : i + 3] == "**/":
            out.append("(?:.*/)?")
            i += 3
        elif pattern[i : i + 3] == "/**" and i + 3 == n:
            out.append("(?:/.*)?")
            i += 3
        elif pattern[i : i + 2] == "**":
            out.append(".*")
            i += 2
        elif pattern[i] == "*":
            out.append("[^/]*")
            i += 1
        elif pattern[i] == "?":
            out.append("[^/]")
            i += 1
        else:
            out.append(re.escape(pattern[i]))
            i += 1
    out.append(r"\Z")
    return re.match("".join(out), path) is not None

# mise installs the language servers and formatters that Neovim starts.
MISE_TOOLS = ("stylua", "lua-language-server", "terraform-ls", "github:clojure-lsp/clojure-lsp", "github:weavejester/cljfmt")
SECRET_RE = re.compile(r"\b(sk-|gh[opsu]_|github_pat_|glpat-|xox[abp]-|AKIA|AIza)[\w-]{12,}|/Users/[A-Za-z0-9._-]+/")
# Stand-ins for the programs .zshrc starts, then what a new shell must do with it.
ZSH_STUBS = {
    ".oh-my-zsh/oh-my-zsh.sh": "",
    ".p10k.zsh": "echo p10k",
    ".local/share/google-cloud-sdk/path.zsh.inc": "echo gcloud-path",
    ".local/share/google-cloud-sdk/completion.zsh.inc": "echo gcloud-completion",
    ".local/bin/mise": 'echo "MISE=$1"',
    ".local/bin/zoxide": """[ "$*" = "init --cmd cd zsh" ] && echo 'cd() { echo zoxide "$@"; }'""",
    ".local/bin/claude": 'echo claude $ANTHROPIC_BASE_URL $ANTHROPIC_AUTH_TOKEN $ANTHROPIC_CUSTOM_MODEL_OPTION "$@"',
    ".local/bin/codex": 'echo codex "$@"',
    ".local/bin/pi": 'echo pi "$@"',
    ".lmstudio/bin/lms": "true",
}
ZSH_SCRIPT = """source "$1" && print $DOCKER_CONTEXT $MISE $TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE && command -v lms >/dev/null && cd proj
claude-lms; claude-lms some/model -p hi; claude-lms -- -c
codex-lms; codex-lms some/model exec; codex-lms -- resume
pi-lms; pi-lms some/model -x; pi-lms -- -y"""
QWEN = "qwen/qwen3.6-27b"
CLAUDE = "claude http://127.0.0.1:1234 lmstudio"
CODEX, PI = "codex --oss --local-provider lmstudio --model", "pi --provider lmstudio --model"
ZSH_WANT = "\n".join([
    "p10k", "gcloud-path", "gcloud-completion",
    "colima activate /var/run/docker.sock", "zoxide proj",
    f"{CLAUDE} {QWEN} --model {QWEN}", f"{CLAUDE} some/model --model some/model -p hi", f"{CLAUDE} {QWEN} --model {QWEN} -c",
    f"{CODEX} {QWEN}", f"{CODEX} some/model exec", f"{CODEX} {QWEN} resume",
    f"{PI} {QWEN}", f"{PI} some/model -x", f"{PI} {QWEN} -y",
])
# A test never downloads: Neovim's installers meet a closed port.
OFFLINE = {k: "http://127.0.0.1:9" for k in ("http_proxy", "https_proxy", "all_proxy", "HTTPS_PROXY", "ALL_PROXY")}


def run(cmd: list[str], cwd: Path = ROOT, env: dict[str, str] | None = None) -> tuple[int, str]:
    p = subprocess.run(cmd, cwd=cwd, env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=120)
    return p.returncode, (p.stdout + p.stderr).strip()


def xdg_env(work: Path, data: Path) -> dict[str, str]:
    cfg = work / "cfg"
    if not (cfg / "nvim").exists():
        cfg.mkdir(parents=True, exist_ok=True)
        (cfg / "nvim").symlink_to(NVIM)
    return os.environ | {"XDG_CONFIG_HOME": str(cfg), "XDG_DATA_HOME": str(data), "XDG_STATE_HOME": str(work / "st"), "XDG_CACHE_HOME": str(work / "ch")}


def check_cache_dir() -> Path:
    return Path(os.environ.get("CHECK_CACHE_DIR", Path(os.environ.get("XDG_CACHE_HOME", tempfile.gettempdir())) / "dotfiles-check-data"))


def ensure_mini_test(data: Path) -> None:
    """The data copied from this machine has every locked plugin but mini.test; install it at the lock's commit."""
    sha = json.loads((NVIM / "lazy-lock.json").read_text())["mini.test"]["commit"]
    if (data / "nvim/lazy/mini.test/.git").is_dir():
        return
    src, stamp = check_cache_dir() / "nvim/lazy/mini.test", check_cache_dir() / "nvim/.minitest-sha"
    if not (src / ".git").is_dir() or not stamp.is_file() or stamp.read_text() != sha:
        shutil.rmtree(src, ignore_errors=True)
        src.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "clone", "--quiet", "--filter=blob:none", "https://github.com/nvim-mini/mini.test.git", str(src)], check=True)
        subprocess.run(["git", "-C", str(src), "checkout", "--quiet", sha], check=True)
        stamp.write_text(sha)
    subprocess.run(["cp", CP, str(src), str(data / "nvim/lazy/mini.test")], check=True)


def prepare_nvim_data(work: Path) -> Path:
    if ov := os.environ.get("CHECK_NVIM_DATA"):
        return Path(ov).resolve()
    host, iso = Path.home() / ".local/share/nvim", work / "xdg_data"
    if (host / "lazy/lazy.nvim").is_dir():
        iso.mkdir(parents=True, exist_ok=True)
        subprocess.run(["cp", CP, str(host), str(iso / "nvim")], check=True)
        ensure_mini_test(iso)
        return iso

    cache = check_cache_dir()
    lazy_dir, lock = cache / "nvim/lazy/lazy.nvim", (NVIM / "lazy-lock.json").read_text()
    if not (lazy_dir / ".git").exists():
        lazy_dir.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", str(lazy_dir)], check=True)
        subprocess.run(["git", "-C", str(lazy_dir), "checkout", "--quiet", json.loads(lock)["lazy.nvim"]["commit"]], check=True)
    stamp = cache / "nvim/.lock-stamp"
    if not stamp.exists() or stamp.read_text() != lock:
        benv = xdg_env(work / "boot", cache)
        ts = "+lua vim.api.nvim_exec_autocmds('User',{pattern='TSUpdate'}); require('nvim-treesitter').install({'vim','c_sharp','mermaid','lua','clojure'}):wait(120000)"
        for args, extra in [([], {"NVIM_INSTALL_PLUGINS": "1"}), (["+Lazy! restore", "+qa"], {}), ([ts, "+qa"], {})]:
            subprocess.run(["nvim", "-n", "-i", "NONE", "--headless", *args], env=benv | extra, stdin=subprocess.DEVNULL, check=True)
        stamp.write_text(lock)
    iso.mkdir(parents=True, exist_ok=True)
    subprocess.run(["cp", CP, str(cache / "nvim"), str(iso / "nvim")], check=True)
    return iso


def kill_tree(pid: int) -> None:
    """SIGKILL a process group and everything the process started. Neovim gives each job a group of its own,
    so killing only the group of the test file would leave its child Neovims behind."""
    table = subprocess.run(["ps", "-A", "-o", "pid=,ppid="], capture_output=True, text=True, check=True).stdout.split()
    children: dict[int, list[int]] = {}
    for child, parent in zip(map(int, table[::2]), map(int, table[1::2])):
        children.setdefault(parent, []).append(child)
    tree = [pid]
    for p in tree:
        tree += children.get(p, [])
    for kill, p in [(os.killpg, pid), *((os.kill, p) for p in tree)]:
        try:
            kill(p, signal.SIGKILL)
        except ProcessLookupError:
            pass  # already gone


def write_keys_fixture(keys_json: Path) -> str | None:
    """Write keys.json for the nav tests from the cheatsheet manifest, so they need no Bun and no Node.
    Returns the reason the manifest is unusable, or None when keys.json is written."""
    try:
        manifest = json.loads((ROOT / "apps/dotfiles-cheatsheet/data.manifest.json").read_text())
        if manifest.get("sourcesHash") != sources_hash():
            return "manifest: data.manifest.json is stale. Run: bun run manifest"
        keys = list(manifest["sheets"]["nvim"]["rows"])
        keys += [{"id": "grammar-verb-" + w["key"], "keys": w["key"], "mode": "n"} for w in manifest["grammar"]["verbs"]]
        keys += [{"id": "grammar-object-" + w["key"], "keys": w["key"], "mode": "o"} for w in manifest["grammar"]["objects"]]
    except (OSError, ValueError, KeyError, TypeError) as e:
        return f"manifest: cannot read apps/dotfiles-cheatsheet/data.manifest.json: {e}"
    keys_json.write_text(json.dumps(keys))
    return None


def run_nvim_suite(env: dict[str, str], domain: str | None, keys_json: Path) -> tuple[int, str]:
    """Run every tests/nvim/test_<area>.lua in its own headless Neovim, in parallel.

    One TemporaryDirectory per file (CHECK_SANDBOX), so its child Neovims write state and caches alone.
    A file that runs for 60 s is killed with all it started, so no child Neovim stays behind.
    Seconds per file always print; above 5 s (8 s when CI=true) they warn, never fail.
    """
    # Only test_nav.lua reads the manifest fixture: a broken or stale manifest fails that one file,
    # and the other areas still run and report.
    fixture_err = write_keys_fixture(keys_json) if domain in (None, "nav") else None
    if domain in (None, "nav") and not fixture_err:
        env = env | {"CHECK_KEYS_JSON": str(keys_json)}
    files = sorted((ROOT / "tests/nvim").glob("test_*.lua"))
    if domain is not None:
        files = [f for f in files if f.stem == f"test_{domain}"]
        if not files:
            return 1, f"nvim: no test file for area {domain!r}"

    def one(f: Path) -> tuple[str, int, float, str]:
        if f.name == "test_nav.lua" and fixture_err:
            return f.name, 1, 0.0, fixture_err
        with tempfile.TemporaryDirectory(prefix="nvim-") as td:
            cmd = ["nvim", "--headless", "--noplugin", "-u", str(ROOT / "scripts/minitest.lua")]
            pen = env | OFFLINE | {"CHECK_SPEC": str(f), "CHECK_SANDBOX": td}
            p = subprocess.Popen(
                cmd, cwd=ROOT, env=pen, stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, start_new_session=True,
            )
            ts = time.monotonic()
            try:
                out, _ = p.communicate(timeout=60)
            except subprocess.TimeoutExpired:
                kill_tree(p.pid)
                out, _ = p.communicate()
                out = f"{out or ''}\nTIMEOUT after 60 s: killed {f.name} with all its Neovim children\n"
            out = re.sub(r"\x1b\[[0-9;]*m", "", out or "")  # the colours of mini.test hide words from a search
            return f.name, p.returncode, time.monotonic() - ts, out

    slow = 8.0 if os.environ.get("CI") == "true" else 5.0
    lines, failed = [], 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=min(4, os.cpu_count() or 2)) as pool:
        for name, rc, dt, out in pool.map(one, files):
            line = f"nvim {name}: {dt:5.2f}s"
            line += " WARN: slow domain" if dt > slow else ""
            warns = [l.strip() for l in out.splitlines() if l.strip().startswith("WARN")]
            line += f"  ({'; '.join(warns)})" if warns else ""
            line += " ok" if rc == 0 else " FAIL"
            print(line, flush=True)
            lines.append(line)
            if rc != 0:
                failed += 1
                lines.append(out.strip())
    return (1 if failed else 0), "\n".join(lines)


def check_zsh(rc_file: Path) -> list[str]:
    with tempfile.TemporaryDirectory(prefix="zsh-") as home:
        for rel, body in ZSH_STUBS.items():
            stub = Path(home, rel)
            stub.parent.mkdir(parents=True, exist_ok=True)
            stub.write_text(f"#!/bin/sh\n{body}\n")
            stub.chmod(0o755)
        env = {"HOME": home, "PATH": "/usr/bin:/bin"}
        code, out = run(["zsh", "-f", "-c", ZSH_SCRIPT, "zsh", str(rc_file)], env=env)
    return [] if (code, out) == (0, ZSH_WANT) else [f"zsh: a new shell did not behave as expected:\n{out}"]


def check_dotfiles() -> tuple[int, str]:
    fails, skips = [], []
    tomllib.loads((ROOT / "dotfiles/herdr/config.toml").read_text())  # herdr ignores a file that does not parse
    json.loads((ROOT / "dotfiles/tokeneconomizer/config.json").read_text())  # and TokenEconomizer would use its defaults
    mise = tomllib.loads((ROOT / "dotfiles/mise/config.toml").read_text()).get("tools", {})
    fails += [f"mise: missing {t}" for t in MISE_TOOLS if t not in mise]

    if shutil.which("zsh"):
        fails += check_zsh(ROOT / "dotfiles/zsh/.zshrc")
    else:
        skips.append("zsh behaviour (zsh missing)")

    config = ROOT / "dotfiles/ghostty/config.ghostty"
    mac = "/Applications/Ghostty.app/Contents/MacOS/ghostty"
    if ghostty := (mac if Path(mac).is_file() else shutil.which("ghostty")):
        code, out = run([ghostty, "+validate-config", f"--config-file={config}"])
        if code:
            fails.append(f"ghostty: {out}")
    else:
        skips.append("ghostty +validate-config (ghostty missing)")

    for p in sorted((ROOT / "dotfiles").rglob("*")):
        if p.is_file():
            text = p.read_text(errors="replace")
            fails += [f"{p.relative_to(ROOT)}: private path or secret: {m[0][:12]}..." for m in SECRET_RE.finditer(text)]
    return (1 if fails else 0), "\n".join(fails + [f"SKIP: {s}" for s in skips]) or "ok"


def run_bombadil_suite(work: Path) -> tuple[int, str]:
    """Run the opt-in Bombadil browser property suite against the built cheatsheet page."""
    if raw_bin := os.environ.get("BOMBADIL_BIN"):
        bin_path = Path(os.path.abspath(raw_bin))
        if not (bin_path.is_file() and os.access(bin_path, os.X_OK)):
            return 1, f"bombadil: BOMBADIL_BIN is not an executable file: {raw_bin}"
        bombadil = str(bin_path)
    else:
        found_bombadil = shutil.which("bombadil")
        if not found_bombadil:
            return 0, "SKIP_ALL: bombadil missing (install bombadil or set BOMBADIL_BIN)"
        bombadil = os.path.abspath(found_bombadil)

    limit = os.environ.get("BOMBADIL_TIME_LIMIT", "60s")
    m = re.fullmatch(r"([1-9]\d*)([smhd])", limit)
    if not m:
        return 1, f"bombadil: invalid BOMBADIL_TIME_LIMIT {limit!r} (expected e.g. 60s, 2m)"
    timeout_secs = int(m.group(1)) * BOMBADIL_UNIT_SECONDS[m.group(2)] + 60

    app = ROOT / "apps/dotfiles-cheatsheet"
    page = app / "dist/index.html"
    found_bun = shutil.which("bun")
    if not found_bun:
        return 0, "SKIP_ALL: bun missing (cannot build apps/dotfiles-cheatsheet/dist/index.html)"
    rc, out = run([os.path.abspath(found_bun), "run", "build"], app)
    if rc:
        return rc, f"bombadil: bun run build failed:\n{out}"

    spec = app / "tests/bombadil/cheatsheet.spec.ts"
    trace = work / "bombadil-cheatsheet.trace"
    cmd = [
        bombadil, "browser", "test",
        "--headless",
        "--time-limit", limit,
        "--exit-on-violation",
        "--output-path", str(trace),
        page.resolve().as_uri(),
        str(spec),
    ]
    p = subprocess.Popen(
        cmd, cwd=ROOT, stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, start_new_session=True,
    )
    try:
        out, _ = p.communicate(timeout=timeout_secs)
    except subprocess.TimeoutExpired:
        kill_tree(p.pid)
        out, _ = p.communicate()
        out = f"{out or ''}\nTIMEOUT after {timeout_secs}s: killed bombadil and its browser children\n"
    except BaseException:
        kill_tree(p.pid)
        p.wait()
        raise
    out = (out or "").strip()
    if p.returncode != 0:
        if trace.is_file():
            saved = Path(tempfile.gettempdir()) / f"bombadil-cheatsheet-{int(time.time())}.trace"
            try:
                shutil.copy2(trace, saved)
                out = f"{out}\nTrace saved to {saved}".strip()
            except OSError as exc:
                out = f"{out}\nFailed to save trace to {saved}: {exc}".strip()
        return p.returncode, out
    if trace_out := os.environ.get("BOMBADIL_TRACE_OUT"):
        if trace.is_file():
            try:
                shutil.copy2(trace, trace_out)
            except OSError as exc:
                return 1, f"{out}\nFailed to copy trace to {trace_out}: {exc}".strip()
    return 0, out or "ok"


def ignore_template_mise_config() -> None:
    """Ensure mise shims never load dotfiles/mise/config.toml as a workspace config."""
    template = str(ROOT / "dotfiles/mise/config.toml")
    existing = [p for p in os.environ.get("MISE_IGNORED_CONFIG_PATHS", "").split(os.pathsep) if p]
    if template not in existing:
        os.environ["MISE_IGNORED_CONFIG_PATHS"] = os.pathsep.join([*existing, template])


def changed_files(base: str | None) -> tuple[list[str], list[str]]:
    """Return (changed, deleted) repo-relative POSIX paths against base (default: HEAD + untracked)."""
    ref = base or "HEAD"
    rev = subprocess.run(
        ["git", "rev-parse", "--verify", "--end-of-options", f"{ref}^{{tree}}"],
        cwd=ROOT, stdin=subprocess.DEVNULL, capture_output=True, text=True,
    )
    if rev.returncode != 0:
        raise RuntimeError(f"invalid --base revision {ref!r}: {(rev.stderr or rev.stdout).strip()}")
    tree_id = rev.stdout.strip()
    diff = subprocess.run(
        ["git", "diff", "--name-status", "-z", tree_id, "--"],
        cwd=ROOT, stdin=subprocess.DEVNULL, capture_output=True, text=True,
    )
    if diff.returncode != 0:
        raise RuntimeError(f"git diff --name-status {ref} failed: {(diff.stderr or diff.stdout).strip()}")

    changed: list[str] = []
    deleted: list[str] = []
    tokens = [t for t in diff.stdout.split("\0") if t]
    i = 0
    while i < len(tokens):
        status = tokens[i]
        if status.startswith(("R", "C")):
            if i + 2 >= len(tokens):
                break
            old_path, new_path = tokens[i + 1], tokens[i + 2]
            if status.startswith("R"):
                deleted.append(old_path)
            changed.append(new_path)
            i += 3
        else:
            if i + 1 >= len(tokens):
                break
            path = tokens[i + 1]
            if status.startswith("D"):
                deleted.append(path)
            else:
                changed.append(path)
            i += 2

    untracked = subprocess.run(
        ["git", "ls-files", "--others", "--exclude-standard", "-z"],
        cwd=ROOT, stdin=subprocess.DEVNULL, capture_output=True, text=True, check=True,
    )
    changed.extend(p for p in untracked.stdout.split("\0") if p)
    return changed, deleted


def select_affected(base: str | None, fast: bool) -> list[str]:
    """Select default suites affected by changes relative to base (default: HEAD)."""
    candidates = [k for k in SUITES if not (fast and k == "luals")]
    changed, deleted = changed_files(base)
    if not changed and not deleted:
        return []
    all_paths = [*changed, *deleted]
    if any(glob_match(p, g) for p in all_paths for g in FULL_TRIGGER_GLOBS):
        return candidates
    selected: list[str] = []
    for suite in candidates:
        if suite == "static" and deleted:
            selected.append(suite)
            continue
        if suite == "hooks":
            if changed or any(glob_match(p, g) for p in deleted for g in SUITE_GLOBS["hooks"]):
                selected.append(suite)
            continue
        if suite == "leak":
            if changed or any(glob_match(p, g) for p in deleted for g in (".gitleaks.toml", "tools/leak-scan.py")):
                selected.append(suite)
            continue
        if any(glob_match(p, g) for p in all_paths for g in SUITE_GLOBS[suite]):
            selected.append(suite)
    return selected


def main() -> int:
    ignore_template_mise_config()
    ap = argparse.ArgumentParser()
    ap.add_argument("--fast", action="store_true")
    ap.add_argument("--only", help=f"one of {ALL_SUITES} (opt-in: {OPT_IN_SUITES}), or nvim:<area> for one tests/nvim/test_<area>.lua")
    ap.add_argument("--affected", action="store_true", help="run only default suites affected by git changes")
    ap.add_argument("--base", help="git base revision for --affected (default: HEAD)")
    args = ap.parse_args()
    if args.affected and args.only:
        ap.error("--affected cannot be combined with --only")
    if args.base and not args.affected:
        ap.error("--base requires --affected")
    domain = None
    if args.only and args.only.startswith("nvim:"):
        domain = args.only.split(":", 1)[1]
        args.only = "nvim"
    if args.only and args.only not in ALL_SUITES:
        ap.error(f"invalid --only {args.only!r}: choose from {', '.join(ALL_SUITES)} or nvim:<area>")
    if args.affected:
        try:
            selected = select_affected(args.base, args.fast)
        except RuntimeError as exc:
            print(f"ERROR: {exc}", file=sys.stderr)
            return 2
        if not selected:
            print("AFFECTED: no suites matched changed files; 0 run")
            return 0
        print(f"AFFECTED: running {', '.join(selected)}", flush=True)
    else:
        selected = [args.only] if args.only else [k for k in SUITES if not (args.fast and k == "luals")]
    # Each suite asks only for what it needs, so the sync tests also run on a machine with nothing but Python.
    needs_vimrt = not {"nvim", "luals", "cheatsheet"}.isdisjoint(selected)
    needs_plugins = not {"nvim", "luals"}.isdisjoint(selected)

    with tempfile.TemporaryDirectory(prefix="dotfiles-check-") as td:
        work = Path(td)
        data = prepare_nvim_data(work) if needs_plugins else work
        vimrt = run(["nvim", "--clean", "--headless", "+lua io.write(vim.env.VIMRUNTIME)", "+qa"])[1] if needs_vimrt else ""
        keys_json, luarc = work / "keys.json", work / "luarc.json"
        luarc.write_text(json.dumps({
            "runtime.version": "LuaJIT", "runtime.path": ["lua/?.lua", "lua/?/init.lua"],
            "workspace.checkThirdParty": False, "workspace.library": [f"{vimrt}/lua", str(data / "nvim/lazy")],
            "diagnostics.neededFileStatus": {"incomplete-signature-doc": "Any", "missing-global-doc": "Any", "missing-local-export-doc": "Any"},
        }))
        env = os.environ | {"CHECK_REPO": str(ROOT), "CHECK_DATA_HOME": str(data), "CHECK_VIMRUNTIME": vimrt, "CHECK_FAST": "1" if args.fast else ""}

        def check_markdown_links() -> list[str]:
            link_re = re.compile(r'(?<!\!)\[[^\]]+\]\(([^)\s]+)(?:\s+"[^"]*")?\)')
            dead = []
            for mf in sorted(ROOT.rglob("*.md")):
                if any(part in (".git", "node_modules") for part in mf.parts):
                    continue
                in_fence = False
                for lineno, line in enumerate(mf.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                    if line.lstrip().startswith("```"):
                        in_fence = not in_fence
                        continue
                    if in_fence:
                        continue
                    for m in link_re.finditer(line):
                        raw = m.group(1)
                        if raw.startswith(("http://", "https://", "mailto:", "#", "<")):
                            continue
                        target = raw.split("#", 1)[0].split("?", 1)[0]
                        if not target:
                            continue
                        if not (mf.parent / target).resolve().exists():
                            dead.append(f"dead markdown link: {mf.relative_to(ROOT)}:{lineno} -> {raw}")
            return dead

        def suite_static() -> tuple[int, str]:
            skips = []
            if dead := check_markdown_links():
                return 1, "[markdown-links]\n" + "\n".join(dead)
            if shutil.which("stylua"):
                rc, out = run(["stylua", "--check", "."], NVIM, env)
                if rc: return rc, f"[stylua]\n{out}"
            else:
                skips.append("SKIP: stylua --check (stylua missing)")
            rc, out = run(["nvim", "-l", "scripts/check-types.lua"], NVIM, env)
            return (rc, f"[check-types]\n{out}") if rc else (0, "\n".join(skips) or "ok")

        py = [sys.executable, "-I"]
        suites = {
            "static": suite_static,
            "sync": lambda: run([*py, str(ROOT / "tools/tests/test_dotfiles_sync.py")], ROOT, env),
            "hooks": lambda: run([*py, str(ROOT / "tools/tests/test_hooks.py")], ROOT, env),
            "dotfiles": check_dotfiles,
            "nvim": lambda: run_nvim_suite(env, domain, keys_json),
            "cheatsheet": lambda: run([*py, str(ROOT / "tools/tests/test_cheatsheet.py")], ROOT, env),
            "luals": lambda: (0, "SKIP_ALL: lua-language-server missing") if not shutil.which("lua-language-server") else run(["lua-language-server", "--check=.", "--checklevel=Warning", f"--configpath={luarc}"], NVIM, env),
            "leak": lambda: run([*py, str(ROOT / "tools/leak-scan.py")], ROOT, env),
            "bombadil": lambda: run_bombadil_suite(work),
        }
        t0, passed, skipped, failed, opt_skips = time.monotonic(), 0, 0, 0, 0

        def run_one(k: str) -> tuple[str, int, float, str]:
            ts = time.monotonic()
            rc, out = suites[k]()
            return k, rc, time.monotonic() - ts, out

        def report(k: str, rc: int, dt: float, out: str) -> None:
            nonlocal passed, skipped, failed, opt_skips
            lines = [l.strip() for l in out.splitlines()]
            skip_all = [l.removeprefix("SKIP_ALL: ") for l in lines if l.startswith("SKIP_ALL:") or "NOT SCANNED" in l]
            part = [l.removeprefix("SKIP: ") for l in lines if l.startswith("SKIP:")]
            if rc:
                failed += 1
                print(f"FAIL  {k:11s}  {dt:5.2f}s\n--- {k} ---\n{out}\n---")
            elif skip_all:
                skipped += 1
                print(f"SKIP  {k:11s}  {dt:5.2f}s  ({'; '.join(skip_all)})")
            else:
                passed += 1
                opt_skips += len(part)
                print(f"{'PASS*' if part else 'PASS '} {k:11s}  {dt:5.2f}s" + (f"  (SKIP: {'; '.join(part)})" if part else ""))

        if len(selected) == 1:
            report(*run_one(selected[0]))
        else:
            with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
                for res in pool.map(run_one, selected):
                    report(*res)

        extra = f", {opt_skips} optional skipped" if opt_skips else ""
        print(f"TOTAL {passed} passed, {skipped} skipped, {failed} failed{extra} in {time.monotonic() - t0:.2f}s")
        return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
