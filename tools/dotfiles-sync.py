#!/usr/bin/env python3
"""Copy my dotfiles between this repository and this machine, with rsync.

  tools/dotfiles-sync.py                 list what differs
  tools/dotfiles-sync.py pull NAME...    machine -> repository. Then read `git diff`: git keeps the old version
  tools/dotfiles-sync.py push NAME...    repository -> machine. The old files go to ~/.local/state/dotfiles-backup/

NAME is a folder in dotfiles/, such as nvim. Both commands make an exact copy, so they also delete.
omp, cursor and copilot are the exception: their folders hold other things too, so only the repository's files
are copied and nothing is deleted. For a named omp profile, set OMP_PROFILE=name.
They check every NAME before they copy the first one, so a refusal changes nothing.
It runs on the Python that comes with Apple's command line tools, so a new Mac needs no other install.
"""
import json, os, re, shutil, subprocess, sys, tempfile, time
from pathlib import Path

ROOT, HOME = Path(__file__).resolve().parent.parent, Path.home()

def omp_agent_dir():
    """The folder omp reads, chosen the way omp chooses it (omp://settings.md)."""
    profile = os.environ.get("OMP_PROFILE", os.environ.get("PI_PROFILE", "")).strip()
    if profile and profile != "default":
        return HOME / ".omp/profiles" / profile / "agent"
    return Path(os.environ.get("PI_CODING_AGENT_DIR") or HOME / ".omp/agent")

LIVE = {  # a folder is copied whole; a single file leaves the logs and sessions beside it alone
    "nvim": HOME / ".config/nvim",
    "herdr": HOME / ".config/herdr/config.toml",
    "ghostty": HOME / "Library/Application Support/com.mitchellh.ghostty/config.ghostty",
    "lazygit": HOME / "Library/Application Support/lazygit/config.yml",
    "zsh": HOME / ".zshrc",
    "mise": HOME / ".config/mise/config.toml",
    # The settings file only: the same folder holds the clone, learned facts and sessions.
    "tokeneconomizer": Path(os.environ.get("TOKENECONOMIZER_HOME") or HOME / ".tokeneconomizer") / "config.json",
    "omp": omp_agent_dir(),
    "cursor": HOME / ".cursor",
    "copilot": Path(os.environ.get("COPILOT_HOME") or HOME / ".copilot"),
}
SHARED = ("omp", "cursor", "copilot")  # file by file, never deleting: these folders are not only ours
REPO = {name: ROOT / "dotfiles" / name / ("" if name in ("nvim", *SHARED) else live.name) for name, live in LIVE.items()}
SECRETS = [
    re.compile(r"\b(sk-|gh[opsu]_|github_pat_|glpat-|xox[abp]-|AKIA|AIza|eyJ)[\w-]{12,}"),  # known token shapes
    re.compile(r"export \w*(TOKEN|SECRET|PASSWORD|API_?KEY)\w*=[\"']?[^\"'$\s]"),
    re.compile(r"^\s*-?\s*type:\s*[\"']?plain\b"),  # omp's secrets.yml entry that holds the secret itself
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

def pairs(name):
    """(repository path, live path) for everything that NAME copies."""
    repo, live = REPO[name], LIVE[name]
    if name not in SHARED:
        return [(repo, live)]
    files = (p for p in sorted(repo.rglob("*")) if p.is_file() and p.name != ".DS_Store" and "__pycache__" not in p.parts)
    # resolve(): copilot's script is a link to cursor's, and rsync skips a link
    return [(p.resolve(), live / p.relative_to(repo)) for p in files]

def status():
    worst = 0  # as diff counts: 1 is a difference, 2 is a failed comparison
    for name in LIVE:
        for repo, live in pairs(name):
            if repo.exists() and live.exists():
                worst = max(worst, subprocess.run(["diff", "-rq", "-x", ".git", "-x", ".DS_Store", str(repo), str(live)]).returncode)
            elif repo.exists() or live.exists():
                worst = max(worst, 1)
                print(f"{live if name in SHARED else name}: only {'in the repository' if repo.exists() else 'on this machine'}", flush=True)
    return worst

def entries(path, text):
    """The separate settings in a list file that a person may have added to."""
    if path.name == "hooks.json":
        return {(event, json.dumps(hook, sort_keys=True)) for event, hooks in json.loads(text).get("hooks", {}).items() for hook in hooks}
    if path.name == "secrets.yml":
        blocks = re.split(r"(?m)^(?=- )", re.sub(r"(?m)^\s*#.*\n?", "", text))
        return {block.strip() for block in blocks if block.strip()}
    return set()

def lost_entries(repo, live):
    """What a push would take away: entries in the live file that no commit of this repository ever had."""
    if repo.name not in ("hooks.json", "secrets.yml") or not live.exists():
        return set()
    path = repo.relative_to(ROOT).as_posix()
    ours = set().union(*(entries(repo, git("show", f"{commit}:{path}")) for commit in git("log", "--diff-filter=AM", "--format=%H", "--", path).split()))
    return entries(live, live.read_text()) - ours

def refusal(command, name):
    """Why this copy must not happen, or None."""
    folder = name == "nvim"
    if not pairs(name):
        return "this branch has no such config"
    for repo, live in pairs(name):
        for path in (repo, live):  # rsync would put a file inside a folder of the same name
            if path.exists() and path.is_dir() != folder:
                return f"{path} must be a {'folder' if folder else 'file'}"
    if command == "push":
        if not (REPO[name].exists() and git("ls-tree", "HEAD", "--", str(REPO[name]))):
            return "this branch has no such config"
        for repo, live in pairs(name):
            try:
                lost = lost_entries(repo, live)
            except (ValueError, AttributeError, TypeError):
                return f"cannot read the entries in {live}, so a push could lose some"
            if lost:  # never print them: an entry can hold a secret
                return (f"{live} has {len(lost)} entries that are not in this repository, and a push would remove them. "
                        "Move them out of that file first. Never commit a secret value to this repository.")
        return None
    if missing := [str(live) for _, live in pairs(name) if not live.exists()]:
        return f"nothing at {', '.join(missing)}"
    if git("status", "--porcelain", "--", str(REPO[name])):
        return "commit the changes in the repository first"
    if private := [line for _, live in pairs(name) for line in private_lines(live)]:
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
            for repo, live in pairs(name):
                copy(live, repo)
        return
    backups = HOME / ".local/state/dotfiles-backup"
    backups.mkdir(parents=True, exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix=time.strftime("%Y%m%d-%H%M%S-"), dir=backups))
    print(f"backup: {backup}", flush=True)
    for name in names:
        for repo, live in pairs(name):
            if live.exists():
                saved = backup / name / (live.relative_to(LIVE[name]) if name in SHARED else live.name)
                saved.parent.mkdir(parents=True, exist_ok=True)
                (shutil.copytree if live.is_dir() else shutil.copy2)(live, saved)
            copy(repo, live)

if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
