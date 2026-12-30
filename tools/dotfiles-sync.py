#!/usr/bin/env python3
"""Copy my dotfiles between this repository and this machine, with rsync.

  tools/dotfiles-sync.py                 list what differs
  tools/dotfiles-sync.py pull NAME...    machine -> repository. Then read `git diff`: git keeps the old version
  tools/dotfiles-sync.py push NAME...    repository -> machine. The old files go to ~/.local/state/dotfiles-backup/

NAME is a folder in dotfiles/, such as nvim. Both commands make an exact copy, so they also delete.
They check every NAME before they copy the first one, so a refusal changes nothing.
It runs on the Python that comes with Apple's command line tools, so a new Mac needs no other install.
"""
import re, shutil, subprocess, sys, tempfile, time
from pathlib import Path

ROOT, HOME = Path(__file__).resolve().parent.parent, Path.home()
LIVE = {  # a folder is copied whole; a single file leaves the logs and sessions beside it alone
    "nvim": HOME / ".config/nvim",
    "herdr": HOME / ".config/herdr/config.toml",
    "ghostty": HOME / "Library/Application Support/com.mitchellh.ghostty/config.ghostty",
    "zsh": HOME / ".zshrc",
    "mise": HOME / ".config/mise/config.toml",
}
REPO = {name: ROOT / "dotfiles" / name / ("" if name == "nvim" else live.name) for name, live in LIVE.items()}
SECRETS = [
    re.compile(r"\b(sk-|gh[opsu]_|github_pat_|glpat-|xox[abp]-|AKIA|AIza|eyJ)[\w-]{12,}"),  # known token shapes
    re.compile(r"export \w*(TOKEN|SECRET|PASSWORD|API_?KEY)\w*=[\"']?[^\"'$\s]"),
    # In any language, a long value that looks like a key and not like code: `tokens = keys.trim()` is fine.
    re.compile(r"\w*(TOKEN|SECRET|PASSWORD|API_?KEY|CREDENTIAL)\w*\s*[=:]\s*[\"']?(?![$<])[\w+/=.~-]{16,}(?=[\"'\s;,]|$)", re.I),
]

def git(*args):
    return subprocess.run(["git", "-C", str(ROOT), *args], check=True, capture_output=True, text=True).stdout

def private_lines(live):
    for file in [live] if live.is_file() else sorted(p for p in live.rglob("*") if p.is_file()):
        for number, line in enumerate(file.read_text(errors="replace").splitlines(), 1):
            if str(HOME) in line or any(secret.search(line) for secret in SECRETS):
                yield f"{file}:{number}"

def status():
    worst = 0  # as diff counts: 1 is a difference, 2 is a failed comparison
    for name, live in LIVE.items():
        repo = REPO[name]
        if repo.exists() and live.exists():
            worst = max(worst, subprocess.run(["diff", "-rq", "-x", ".git", "-x", ".DS_Store", str(repo), str(live)]).returncode)
        elif repo.exists() or live.exists():
            worst = max(worst, 1)
            print(f"{name}: only {'in the repository' if repo.exists() else 'on this machine'}", flush=True)
    return worst

def refusal(command, name):
    """Why this copy must not happen, or None."""
    repo, live = REPO[name], LIVE[name]
    for path in (repo, live):  # rsync would put a file inside a folder of the same name
        if path.exists() and path.is_dir() != (name == "nvim"):
            return f"{path} must be a {'folder' if name == 'nvim' else 'file'}"
    if command == "push":
        return None if repo.exists() and git("ls-tree", "HEAD", "--", str(repo)) else "this branch has no such config"
    if not live.exists():
        return f"nothing at {live}"
    if git("status", "--porcelain", "--", str(repo)):
        return "commit the changes in the repository first"
    if private := list(private_lines(live)):
        return "a secret or my home path, and this repository is meant to be public:\n" + "\n".join(private)

def copy(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    slash = "/" if source.is_dir() else ""
    subprocess.run(["rsync", "-rci", "--delete", "--exclude=.git", "--exclude=.DS_Store", f"{source}{slash}", f"{target}{slash}"], check=True)

def main(command="status", *names):
    if command == "status" and not names:
        return status()
    if command not in ("pull", "push") or not names or set(names) - set(LIVE):
        sys.exit(f"{__doc__}\nNames: {', '.join(LIVE)}")
    names = dict.fromkeys(names)  # each name once
    if refusals := [f"{name}: {why}" for name in names if (why := refusal(command, name))]:
        sys.exit("\n".join(refusals))
    if command == "pull":
        for name in names:
            copy(LIVE[name], REPO[name])
        return
    backups = HOME / ".local/state/dotfiles-backup"
    backups.mkdir(parents=True, exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix=time.strftime("%Y%m%d-%H%M%S-"), dir=backups))
    print(f"backup: {backup}", flush=True)
    for name in names:
        live = LIVE[name]
        if live.exists():
            (backup / name).mkdir()
            (shutil.copytree if live.is_dir() else shutil.copy2)(live, backup / name / live.name)
        copy(REPO[name], live)

if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
