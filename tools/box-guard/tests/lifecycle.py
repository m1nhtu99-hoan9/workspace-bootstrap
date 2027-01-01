#!/usr/bin/env python3
"""Life cycle of a session: what comes back, what is asked, and what stays.

Usage: tools/box-guard/tests/lifecycle.py [TEST ...]
Needs the built box-guard, the image and `container system start`.
"""
import hashlib
import os
from pathlib import Path
import shlex
import shutil
import signal
import subprocess
import time
import zlib

import box_rig
from box_rig import AGENT_BOX, TOKEN, boxes, processes, run, until

OSC52 = b"\x1b]52;"
COMMIT = "echo work >work.txt && git add work.txt && git commit -qm work"


def preflight(rig):
    # A terminal with another locale must ask for the same image.
    names = set()
    for locale in ("C", "en_US.UTF-8"):
        env = {k: v for k, v in rig.env.items() if not k.startswith("LC_")} | {"LANG": locale, "PATH": rig.env["PATH"]}
        shim = rig.work / "shim/container"
        original = shim.read_text()
        shim.write_text('#!/bin/sh\n[ "$1 $2" != "image inspect" ] || exit 1\n' + original.split("\n", 1)[1])
        terminal = box_rig.Terminal([AGENT_BOX], str(rig.repository()), env)
        rig.terminals.append(terminal)
        assert terminal.wait()[0] == 1
        shim.write_text(original)
        names.add(bytes(terminal.output).split(b"image agent-box:")[1].split()[0])
    assert names == {box_rig.image().split(":")[1].encode()}, names
    env = {k: v for k, v in rig.env.items() if k not in ("UPSTREAM_TOKEN", "AGENT_BOX_UPSTREAM")}
    terminal = box_rig.Terminal([AGENT_BOX], str(rig.work), env)
    rig.terminals.append(terminal)
    code, restored = terminal.wait()
    lines = bytes(terminal.output).decode().lstrip(".").split("\r\n")
    missing = [line for line in lines if line.startswith("agent-box: ")]
    assert code == 1 and restored and len(missing) == 3 and all("Fix: " in line for line in missing), (code, lines)
    assert "AGENT_BOX_UPSTREAM" in missing[0] and "UPSTREAM_TOKEN" in missing[1] and "repository" in missing[2]
    piped = subprocess.run([AGENT_BOX], cwd=rig.repository(), env=rig.env, stdin=subprocess.DEVNULL,
                           capture_output=True, text=True, timeout=30)
    assert piped.returncode == 1 and "needs a terminal" in piped.stderr and not rig.mine(), piped.stderr


def commit_comes_back(rig):
    repo = rig.repository()
    (repo / "draft.txt").write_text("not committed on the Mac\n")
    base = rig.git(repo, "rev-parse", "HEAD")
    index, config = (repo / ".git/index").read_bytes(), (repo / ".git/config").read_bytes()
    terminal, name = rig.session(repo)
    terminal.command("ls; " + COMMIT)
    assert b"uncommitted changes stay on the Mac" in terminal.output
    assert b"draft.txt" not in terminal.output, "uncommitted Mac file reached the box"
    # The token may be in the broker, and in the script that the user's shell started with it.
    for line in run("/bin/ps", "-axwwE", "-o", "command=").splitlines():
        if TOKEN in line:
            assert "box-guard broker" in line or "bin/agent-box" in line and "box-guard tty" not in line, line[:200]
    assert TOKEN not in processes(), "the token is in a process argument"
    assert any("box-guard broker" in line and TOKEN in line
               for line in run("/bin/ps", "-axwwE", "-o", "command=").splitlines())
    terminal.type("exit")
    assert terminal.wait() == (0, True)
    ref = f"refs/sandboxes/{name}"
    assert rig.git(repo, "show", f"{ref}:work.txt") == "work\n"
    assert rig.git(repo, "rev-parse", f"{ref}^") == base == rig.git(repo, "rev-parse", "HEAD")
    assert (repo / ".git/config").read_bytes() == config and (repo / ".git/index").read_bytes() == index
    assert not (repo / ".git/FETCH_HEAD").exists() and not (repo / "work.txt").exists()
    assert rig.git(repo, "for-each-ref", "--format=%(refname)").split() == ["refs/heads/main", ref]
    assert f"log -p --stat -m {base.strip()}..{ref}".encode() in terminal.output
    rig.gone(name)


def uncommitted_is_asked_and_open_finishes(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("echo half >half.txt")
    terminal.type("exit")
    terminal.expect("Uncommitted changes detected.")
    terminal.expect("or keep it (k)?")
    terminal.type("x")
    terminal.expect("Uncommitted changes detected.")
    terminal.type("k")
    assert terminal.wait() == (0, True)
    assert rig.state(name) == "stopped" and f"agent-box open {name}".encode() in terminal.output
    other = rig.repository("other")
    later, second = rig.session(other)
    later.expect("")
    assert f"leftover box {name}".encode() in later.output, "the next start did not name the kept box"
    later.type("exit")
    assert later.wait() == (0, True)
    rig.gone(second)
    again = rig.terminal(other, "open", name)
    again.expect("$ ", 60)
    again.command("cat half.txt && git add half.txt && git commit -qm half")
    again.type("exit")
    assert again.wait() == (0, True), bytes(again.output[-1500:])
    assert rig.git(repo, "show", f"refs/sandboxes/{name}:half.txt") == "half\n"
    rig.gone(name)


def side_branch_is_asked(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("git switch -qc side && git commit -qm one --allow-empty && "
                     "git commit -qm two --allow-empty && git switch -q work")
    terminal.type("exit")
    terminal.expect("Commits only on other branches: 2.")
    assert b"Uncommitted" not in terminal.output
    terminal.type("s")
    terminal.expect("$ ")
    terminal.command("git merge -q side")
    terminal.type("exit")
    assert terminal.wait() == (0, True)
    assert rig.git(repo, "log", "--format=%s", f"HEAD..refs/sandboxes/{name}").split() == ["two", "one"]
    rig.gone(name)


def destroy_keeps_the_commits(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command(COMMIT + " && echo half >half.txt")
    terminal.type("exit")
    terminal.expect("or keep it (k)?")
    terminal.type("d")
    assert terminal.wait() == (0, True)
    ref = f"refs/sandboxes/{name}"
    assert rig.git(repo, "ls-tree", "--name-only", ref).split() == ["README.md", "work.txt"]
    rig.gone(name)


def closed_terminal_keeps_the_box(rig):
    # The last case: no hang-up signal reaches the script, and nothing is uncommitted.
    for at_question, shell in ((False, ()), (True, ()), (False, ("ABX_NO_FORWARD",))):
        repo = rig.repository()
        terminal, name = rig.session(repo, shell=shell)
        terminal.command("echo half >half.txt" if at_question else COMMIT)
        if at_question:
            terminal.type("exit")
            terminal.expect("or keep it (k)?")
        folder = "/tmp/abx." + name.removeprefix("abx-")
        terminal.hang_up()
        until(lambda: rig.state(name) == "stopped" and not os.path.exists(folder), "the kept, stopped box")
        until(lambda: folder not in processes() and name not in processes(), "no process of the session", 10)
        delete = subprocess.run([AGENT_BOX, "delete", name], env=rig.env, capture_output=True, timeout=30)
        assert delete.returncode == 0 and rig.state(name) == "absent", delete.stderr


def killed_script_keeps_the_box(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo, shell=("ABX_LINGER",))
    terminal.command(COMMIT)
    folder = "/tmp/abx." + name.removeprefix("abx-")
    os.kill(int(open(folder + "/pid").read()), signal.SIGKILL)

    def stopped():
        terminal.pump()
        running = processes().splitlines()
        return not any(f"broker {folder}" in line or "box-guard tty" in line and name in line for line in running)

    until(stopped, "the broker and the screen filter to stop", 10)
    assert rig.state(name) == "running"
    later, second = rig.session(rig.repository("other"))
    assert f"leftover box {name}".encode() in later.output
    later.type("exit")
    assert later.wait() == (0, True)
    rig.gone(second)
    again = rig.terminal(repo, "open", name)
    again.expect("$ ", 60)
    again.type("exit")
    assert again.wait() == (0, True), bytes(again.output[-1500:])
    assert rig.git(repo, "show", f"refs/sandboxes/{name}:work.txt") == "work\n"
    rig.gone(name)


def running_box_refuses_delete_and_open(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command(COMMIT)
    delete = subprocess.run([AGENT_BOX, "delete", name], env=rig.env, capture_output=True, text=True, timeout=30)
    assert delete.returncode == 1 and f"{name} is in use" in delete.stderr, (delete.returncode, delete.stderr)
    second = rig.terminal(repo, "open", name)
    assert second.wait()[0] == 1 and f"{name} is in use".encode() in second.output, bytes(second.output[-1500:])
    assert rig.state(name) == "running"
    terminal.type("exit")
    assert terminal.wait() == (0, True), bytes(terminal.output[-1500:])
    assert rig.git(repo, "show", f"refs/sandboxes/{name}:work.txt") == "work\n"
    rig.gone(name)
    # A name without a box leaves no lock file behind.
    lock = "/tmp/abx." + name.removeprefix("abx-") + ".lock"
    for verb in ("delete", "open"):
        terminal = rig.terminal(repo, verb, name)
        assert terminal.wait()[0] == 1 and f"no box named {name}".encode() in terminal.output
        assert not os.path.exists(lock), f"{verb} left a lock file"


def signal_to_the_launcher_alone_stops_the_session(rig):
    for number in (signal.SIGTERM, signal.SIGHUP):
        repo = rig.repository()
        terminal, name = rig.session(repo)
        folder = "/tmp/abx." + name.removeprefix("abx-")
        # A resize must not end the session, and a typed Ctrl-C must reach the program in the box.
        terminal.size(30, 90)
        terminal.type("sleep 600")
        time.sleep(1)
        os.write(terminal.master, b"\x03")
        time.sleep(1)
        terminal.command("true")
        os.kill(int(Path(folder + "/pid").read_text()), number)
        assert terminal.wait(20) == (128 + number, True), bytes(terminal.output[-1500:])
        assert rig.state(name) == "stopped" and f"agent-box open {name}".encode() in terminal.output
        until(lambda: folder not in processes() and name not in processes(), "no process of the session", 10)


def failed_stop_or_delete_is_said(rig):
    shim = rig.work / "shim/container"
    shim.write_text(shim.read_text().replace("\n", "\ncase $1 in stop | delete) exit 1 ;; esac\n", 1))
    for keep in (False, True):
        terminal, name = rig.session(rig.repository())
        if keep:
            terminal.command("echo half >half.txt")
        terminal.type("exit")
        if keep:
            terminal.expect("or keep it (k)?")
            terminal.type("k")
        assert terminal.wait() == (1, True), bytes(terminal.output[-1500:])
        said = f"could not {'stop' if keep else 'delete'} box {name}"
        assert said.encode() in terminal.output and f"agent-box delete {name}".encode() in terminal.output
    delete = subprocess.run([AGENT_BOX, "delete", name], env=rig.env, capture_output=True, text=True, timeout=30)
    assert delete.returncode == 1 and f"could not delete box {name}" in delete.stderr, delete.stderr


def printed_commands_survive_a_space_in_the_path(rig):
    copy = Path(os.path.realpath(rig.work)) / "check out"
    for part in ("bin", "lib", "tools/box-guard/image"):
        shutil.copytree(box_rig.ROOT / part, copy / part)
    script = str(copy / "bin/agent-box")

    def printed(env):
        terminal = box_rig.Terminal([script], str(rig.repository()), env)
        rig.terminals.append(terminal)
        return terminal

    # Nothing is built for the copy, and the image counts as missing.
    shim = rig.work / "shim/container"
    original = shim.read_text()
    shim.write_text(original.replace("\n", '\n[ "$1 $2" != "image inspect" ] || exit 1\n', 1))
    terminal = printed(rig.env)
    assert terminal.wait()[0] == 1
    fixes = [shlex.split(line.split("Fix: ")[1]) for line in bytes(terminal.output).decode().split("\r\n")
             if "Fix: " in line]
    assert fixes[0][-1] == str(copy / "tools/box-guard/image"), fixes
    assert fixes[1][1] == str(copy / "tools/box-guard"), fixes
    shim.write_text(original)
    (copy / "tools/box-guard/target").symlink_to(box_rig.ROOT / "tools/box-guard/target")
    terminal = printed(rig.env | {"ABX_PLANT": box_rig.SHELL_AGENT})
    terminal.expect("AGENT-READY", 60)
    terminal.command("echo half >half.txt")
    terminal.type("exit")
    terminal.expect("or keep it (k)?")
    terminal.type("k")
    assert terminal.wait() == (0, True)
    line = bytes(terminal.output).decode().split("kept box ")[1].split("\r\n")[0]
    name = line.split(".")[0]
    opened, deleted = line.split("Open: ")[1].split("  Delete: ")
    assert shlex.split(opened) == [script, "open", name] and shlex.split(deleted) == [script, "delete", name], line


def kept_for_review(rig, repo, terminal, name):
    """The box stays, stopped and named; no bundle and no ref stay on the Mac."""
    assert terminal.wait() == (1, True), bytes(terminal.output[-1500:])
    assert rig.state(name) == "stopped" and f"agent-box open {name}".encode() in terminal.output
    assert not os.path.exists("/tmp/abx." + name.removeprefix("abx-"))
    assert not rig.git(repo, "for-each-ref", "refs/sandboxes")


def oversized_bundle_keeps_the_box(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("head -c 105000000 /dev/urandom >big && git add big && git commit -qm big")
    terminal.type("exit")
    terminal.expect("no complete bundle", 90)
    kept_for_review(rig, repo, terminal, name)


def failed_import_keeps_the_box(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    # A commit with a broken author line: the box accepts it, fsck on the Mac does not.
    terminal.command("printf 'tree %s\\nparent %s\\nauthor x\\ncommitter x\\n\\nbad\\n' "
                     "$(git rev-parse HEAD^{tree} HEAD) >/tmp/c && "
                     "git update-ref HEAD $(git hash-object -t commit -w --literally /tmp/c)")
    terminal.type("exit")
    terminal.expect("import failed")
    kept_for_review(rig, repo, terminal, name)


def broken_export_keeps_the_box(rig):
    # A stream that stops early and still reports success, and a size that cannot be read.
    cut = box_rig.SHELL_AGENT + """
cat >/usr/local/bin/git <<'EOF'
#!/bin/sh
case "$*" in 'bundle create'*) /usr/bin/git "$@" | head -c 200; exit 0 ;; esac
exec /usr/bin/git "$@"
EOF
chmod 755 /usr/local/bin/git /usr/local/bin/omp"""
    for plant, said in ((cut, "import failed"), (box_rig.SHELL_AGENT, "no complete bundle")):
        repo = rig.repository()
        if said == "no complete bundle":
            (rig.work / "shim/wc").write_text("#!/bin/sh\nexit 1\n")
            (rig.work / "shim/wc").chmod(0o755)
        terminal, name = rig.session(repo, plant)
        terminal.command(COMMIT)
        terminal.type("exit")
        terminal.expect(said)
        kept_for_review(rig, repo, terminal, name)


def taken_name_leaves_the_older_box_alone(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("echo half >half.txt")
    terminal.type("exit")
    terminal.expect("or keep it (k)?")
    terminal.type("k")
    assert terminal.wait() == (0, True)
    # The next run draws the same name, as mktemp may do once the folder is gone.
    folder = "/tmp/abx." + name.removeprefix("abx-")
    shim = rig.work / "shim/mktemp"
    shim.write_text(f'#!/bin/sh\n[ "$*" = "-d /tmp/abx.XXXXXX" ] || exec /usr/bin/mktemp "$@"\n'
                    f"mkdir -m 700 {folder} && echo {folder}\n")
    shim.chmod(0o755)
    again = rig.terminal(rig.repository("other"))
    assert again.wait()[0] != 0, bytes(again.output[-1500:])
    assert rig.state(name) == "stopped" and list(rig.mine(repo)) == [name], "the older box was touched"
    assert not os.path.exists(folder)


def dirty_submodule_is_asked(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("git init -q sub && git -C sub commit -qm s --allow-empty && git submodule --quiet add ./sub sub && "
                     "git config -f .gitmodules submodule.sub.ignore all && git add -A && git commit -qm sm && "
                     "echo x >sub/untracked")
    # Without a real submodule, the untracked folder alone would raise the same question.
    terminal.command("git ls-files -s sub | grep -q '^160000 ' && echo submodule-$((40+2))")
    assert b"submodule-42" in terminal.output, bytes(terminal.output[-1500:])
    terminal.type("exit")
    terminal.expect("Uncommitted changes detected.")
    terminal.type("d")
    assert terminal.wait() == (0, True)
    rig.gone(name)


def import_uses_no_user_settings(rig):
    repo = rig.repository()
    rig.git(repo, "config", "fetch.writeCommitGraph", "true")
    rig.git(repo, "config", "--global", "log.showRoot", "false")
    terminal, name = rig.session(repo)
    # A new root commit: only its own diff lists the file.
    terminal.command("git checkout -q --orphan other && git rm -qrf . && echo x >root-only && git add root-only && "
                     "git commit -qm root")
    terminal.type("exit")
    terminal.expect("or keep it (k)?")
    terminal.type("d")
    assert terminal.wait() == (0, True), bytes(terminal.output[-1500:])
    assert b"changed: root-only" in terminal.output, "the file of a root commit is not listed"
    written = list((repo / ".git/objects/info").glob("commit-graph*"))
    assert not written, ("the import wrote a commit graph", written)
    rig.gone(name)


def unsupported_repositories_are_refused(rig):
    source = rig.repository()
    rig.git(source, "commit", "-qm", "second", "--allow-empty")
    shallow, sha256 = rig.work / "shallow", rig.work / "sha256"
    run("git", "clone", "-q", "--depth", "1", f"file://{source}", str(shallow), env=rig.env)
    run("git", "init", "-q", "--object-format=sha256", str(sha256), env=rig.env)
    rig.git(sha256, "commit", "-qm", "base", "--allow-empty")
    for repo in (shallow, sha256):
        terminal = rig.terminal(repo)
        assert terminal.wait() == (1, True)
        lines = [line for line in bytes(terminal.output).split(b"\r\n") if b"agent-box: " in line]
        assert len(lines) == 1 and b"shallow or SHA-256" in lines[0], lines
    assert not rig.mine()


def unpacked_size_is_limited(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("head -c 450000000 /dev/zero >zeros && git add zeros && git commit -qm zeros")
    terminal.type("exit")
    terminal.expect("bytes unpacked, the limit is", 120)
    terminal.expect("import failed")
    kept_for_review(rig, repo, terminal, name)


def zeros_bundle(path, base, size):
    """A small bundle whose one blob unpacks to `size` zero bytes, on top of the commit `base`."""
    def packed(kind, pieces, length):
        header, rest = [kind << 4 | length & 15], length >> 4
        while rest:
            header[-1] |= 128
            header.append(rest & 127)
            rest >>= 7
        squeeze = zlib.compressobj(1)
        return bytes(header) + b"".join(map(squeeze.compress, pieces)) + squeeze.flush()

    def hashed(kind, pieces, length):
        digest = hashlib.sha1(b"%s %d\0" % (kind, length))
        for piece in pieces:
            digest.update(piece)
        return digest.digest()

    chunk = bytes(1 << 24)
    zeros = [chunk] * (size // len(chunk))
    blob = hashed(b"blob", zeros, size)
    tree = b"100644 zeros\0" + blob
    commit = (f"tree {hashed(b'tree', [tree], len(tree)).hex()}\nparent {base}\nauthor a <a@b> 0 +0000\n"
              "committer a <a@b> 0 +0000\n\nzeros\n").encode()
    pack = b"PACK" + (2).to_bytes(4) + (3).to_bytes(4) + packed(3, zeros, size) + \
        packed(2, [tree], len(tree)) + packed(1, [commit], len(commit))
    head = hashed(b"commit", [commit], len(commit)).hex()
    path.write_bytes(f"# v2 git bundle\n-{base} base\n{head} HEAD\n\n".encode() + pack + hashlib.sha1(pack).digest())


def import_has_a_time_limit(rig):
    repo = rig.repository()
    base, bundle = rig.git(repo, "rev-parse", "HEAD").strip(), rig.work / "bomb.bundle"
    zeros_bundle(bundle, base, 4 << 30)
    assert bundle.stat().st_size < 30 << 20
    script = str(box_rig.ROOT / "lib/git-quarantine-pull.sh")
    name = "abx-" + os.urandom(3).hex()

    def imported(*seconds):
        began = time.monotonic()
        result = subprocess.run([script, str(bundle), str(repo), base, name, *seconds], env=rig.env,
                                capture_output=True, text=True, timeout=120)
        assert result.returncode != 0 and not rig.git(repo, "for-each-ref", "refs/sandboxes"), result.stderr
        assert not list(Path("/tmp").glob(f"abx-stage.{name}.*")) and bundle.exists()
        return result.stderr, time.monotonic() - began

    # Control: the pack is sound, and unpacks far past the size limit.
    message, whole = imported()
    assert "bytes unpacked, the limit is" in message, message
    message, limited = imported("1")
    assert "too much CPU time" in message and limited < whole * 0.7, (message, limited, whole)
    assert str(bundle) not in processes(), "git still unpacks after the limit"
    return f"unpacked in {whole:.1f}s without the limit, stopped after {limited:.1f}s with a 1 s limit"


def sessions_do_not_mix(rig):
    one, two = rig.repository("one"), rig.repository("two")
    first, a = rig.session(one)
    second, b = rig.session(two)
    assert a != b and f"leftover box {a}".encode() not in second.output, "a running session was called a leftover"
    first.command("echo A >mine && git add mine && git commit -qm A")
    second.command("echo B >mine && git add mine && git commit -qm B")
    first.type("exit")
    second.type("exit")
    assert first.wait() == (0, True) and second.wait() == (0, True)
    assert rig.git(one, "show", f"refs/sandboxes/{a}:mine") == "A\n"
    assert rig.git(two, "show", f"refs/sandboxes/{b}:mine") == "B\n"
    assert rig.git(one, "for-each-ref", "refs/sandboxes").count("\n") == 1
    rig.gone(a)
    rig.gone(b)


def hostile_answers_are_asked_and_not_printed(rig):
    # Endless, escaped and missing answers, to both questions and to one of them alone.
    status, count = "'status --porcelain'*", "'rev-list --count --branches'*"
    both = f"{status}|{count}"
    for asked, answer in ((both, r"""exec yes "$(printf '\033]52;c;WA==\007JUNK')" """),
                          (both, r"""printf '0\033]52;c;WA==\007JUNK\n'; exit 0"""),
                          (both, "exec sleep 600"), (status, "exit 1"), (count, "exit 1")):
        plant = box_rig.SHELL_AGENT + "\ncat >/usr/local/bin/git <<'EOF'\n#!/bin/sh\ncase \"$*\" in\n" \
            f"{asked}) {answer} ;;\n" \
            "esac\nexec /usr/bin/git \"$@\"\nEOF\nchmod 755 /usr/local/bin/git /usr/local/bin/omp"
        terminal, name = rig.session(rig.repository(), plant)
        terminal.type("exit")
        began = time.monotonic()
        terminal.expect("or keep it (k)?")
        assert time.monotonic() - began < 15, "the questions did not time out"
        assert OSC52 not in terminal.output and b"JUNK" not in terminal.output and len(terminal.output) < 20000
        terminal.type("d")
        assert terminal.wait() == (0, True)
        rig.gone(name)


def file_names_are_shown_harmless(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("printf x >\"$(printf 'red\\033]52;c;WA==\\007\\n\\302\\233name')\" && ln -s /etc link && "
                     "git update-index --add --cacheinfo 160000,$(git rev-parse HEAD),sub && mkdir sub && "
                     "git config core.quotePath false && git add -A && git commit -qm names && "
                     "git rm -q link && git commit -qm unlink")
    # The user's own quoting setting must not weaken the list.
    rig.git(repo, "config", "--global", "core.quotePath", "false")
    terminal.type("exit")
    assert terminal.wait() == (0, True), bytes(terminal.output[-1500:])
    report = bytes(terminal.output[terminal.output.index(b"AUDIT: "):])
    assert b'changed: "red\\033]52;c;WA==\\a\\n\\302\\233name"' in report, report
    assert b"AUDIT: symlink link" in report and b"AUDIT: submodule sub" in report
    assert all(byte in (10, 13) or 32 <= byte < 127 for byte in report.split(b"\x1b[=0u")[0]), report
    rig.gone(name)


def killed_filter_asks_and_leaves_a_usable_terminal(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("printf '\\033[?1049h\\033[?1000h'")
    line = next(l for l in processes().splitlines() if "box-guard tty -- container exec" in l and name in l)
    began = len(terminal.output)
    os.kill(int(line.split()[0]), signal.SIGKILL)
    # Git is clean: only the way the filter ended can raise the question.
    terminal.expect("The session ended abnormally (status 137).")
    terminal.expect("or keep it (k)?")
    reset = subprocess.check_output([box_rig.ROOT / "tools/box-guard/target/debug/box-guard", "reset"])
    assert reset in terminal.output[began:], "screen modes not reset"
    terminal.type("k")
    assert terminal.wait() == (0, True), "terminal settings or descriptor flags stayed changed"
    assert rig.state(name) == "stopped"


def reset_that_blocks_still_ends_the_session(rig):
    # A stalled terminal must not block the reset: the question still comes.
    copy = Path(os.path.realpath(rig.work)) / "blocked"
    for part in ("bin", "lib", "tools/box-guard/image"):
        shutil.copytree(box_rig.ROOT / part, copy / part)
    debug = copy / "tools/box-guard/target/debug"
    debug.mkdir(parents=True)
    real = box_rig.ROOT / "tools/box-guard/target/debug/box-guard"
    (debug / "box-guard").write_text(f'#!/bin/sh\n[ "$1" = reset ] && exec sleep 600\nexec {real} "$@"\n')
    (debug / "box-guard").chmod(0o755)
    repo = rig.repository()
    terminal = box_rig.Terminal([str(copy / "bin/agent-box")], str(repo), rig.env | {"ABX_PLANT": box_rig.SHELL_AGENT})
    rig.terminals.append(terminal)
    terminal.expect("AGENT-READY", 60)
    name = rig.box(repo)
    terminal.command("printf '\\033[?1049h'")
    line = next(l for l in processes().splitlines() if "box-guard tty" in l and name in l)
    os.kill(int(line.split()[0]), signal.SIGKILL)
    began = time.monotonic()
    terminal.expect("or keep it (k)?", 20)
    assert time.monotonic() - began < 15, "a blocked reset delayed the session end"
    terminal.type("k")
    assert terminal.wait() == (0, True), bytes(terminal.output[-1500:])
    delete = subprocess.run([AGENT_BOX, "delete", name], env=rig.env, capture_output=True, timeout=30)
    assert delete.returncode == 0 and rig.state(name) == "absent", delete.stderr


def a_signal_during_run_leaves_no_running_box(rig):
    # A TERM while the box is being made must not leave an unnamed running box.
    shim = rig.work / "shim/container"
    original = shim.read_text()
    shim.write_text(original.replace("\n", '\n[ "$1" = run ] && sleep 4\n', 1))
    terminal = rig.terminal(rig.repository())
    until(lambda: next((l for l in processes().splitlines()
                        if box_rig.CONTAINER in l and " run -d" in l), None), "container run to start")
    script = next(l for l in processes().splitlines() if "bin/agent-box" in l and " -c " not in l
                  and box_rig.CONTAINER not in l and int(l.split()[1]) == terminal.process.pid)
    os.kill(int(script.split()[0]), signal.SIGTERM)
    assert terminal.wait(30) == (143, True), bytes(terminal.output[-1500:])
    assert not list(rig.mine()), ("a signal during container run left a box", list(rig.mine()))
    shim.write_text(original)


def setup_failure_writes_no_raw_guest_bytes(rig):
    # The copy into the box is the one `container exec` whose error text reached the Mac raw.
    plant = box_rig.SHELL_AGENT + """
cat >/usr/local/bin/git <<'EOF'
#!/bin/sh
case "$*" in 'reset -q --hard FETCH_HEAD') printf '\\033]52;c;WA==\\007GUEST-JUNK' >&2; exit 1 ;; esac
exec /usr/bin/git "$@"
EOF
chmod 755 /usr/local/bin/git /usr/local/bin/omp"""
    terminal = rig.terminal(rig.repository(), plant=plant)
    assert terminal.wait() == (1, True), bytes(terminal.output[-800:])
    assert b"could not copy the project into the box" in terminal.output
    assert OSC52 not in terminal.output and b"GUEST-JUNK" not in terminal.output, bytes(terminal.output[-300:])
    assert not rig.mine()


def open_refuses_a_planted_folder_or_lock(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("echo half >half.txt")
    terminal.type("exit")
    terminal.expect("or keep it (k)?")
    terminal.type("k")
    assert terminal.wait() == (0, True)
    folder = "/tmp/abx." + name.removeprefix("abx-")
    os.unlink(folder + ".lock")  # a kept box leaves its lock file behind, unlocked
    planted = rig.work / "planted"
    planted.mkdir()
    planted.chmod(0o700)  # only the symlink is at fault in the first case
    # A symlink in the place of the box folder must not be followed.
    os.symlink(planted, folder)
    opened = rig.terminal(repo, "open", name)
    assert opened.wait(20)[0] == 1 and b"refuse" in opened.output, bytes(opened.output[-400:])
    assert os.listdir(planted) == [] and rig.state(name) == "stopped", os.listdir(planted)
    os.unlink(folder)
    # A real folder with the wrong mode is refused as well.
    os.mkdir(folder, 0o755)
    opened = rig.terminal(repo, "open", name)
    assert opened.wait(20)[0] == 1 and b"refuse" in opened.output, bytes(opened.output[-400:])
    assert os.listdir(folder) == [] and rig.state(name) == "stopped", os.listdir(folder)
    os.rmdir(folder)
    # A planted lock file is refused before anything is written through it.
    (planted / "lock").write_text("")
    os.symlink(planted / "lock", folder + ".lock")
    opened = rig.terminal(repo, "open", name)
    assert opened.wait(20)[0] == 1 and b"refuse" in opened.output, bytes(opened.output[-400:])
    assert rig.state(name) == "stopped"
    os.unlink(folder + ".lock")
    delete = subprocess.run([AGENT_BOX, "delete", name], env=rig.env, capture_output=True, timeout=30)
    assert delete.returncode == 0 and rig.state(name) == "absent", delete.stderr


def a_job_that_commits_after_the_check_is_stopped_first(rig):
    # Every status check must run after the session's writers are stopped: the planted
    # `git` fails while the job of the session is alive, and answers once it is gone.
    plant = box_rig.SHELL_AGENT + """
cat >/usr/local/bin/git <<'EOF'
#!/bin/sh
kill -0 "$(cat /tmp/job.pid 2>/dev/null)" 2>/dev/null && exit 1
exec /usr/bin/git "$@"
EOF
chmod 755 /usr/local/bin/git /usr/local/bin/omp"""
    repo = rig.repository()
    terminal, name = rig.session(repo, plant)
    terminal.type("nohup sh -c 'echo $$ >/tmp/job.pid; sleep 30' >/dev/null 2>&1 & echo started$((20+22))")
    terminal.expect("started42")
    terminal.type("exit")
    assert terminal.wait(30) == (0, True), bytes(terminal.output[-800:])
    assert b"no new commits" in terminal.output, bytes(terminal.output[-800:])
    rig.gone(name)


def a_box_with_a_network_is_refused(rig):
    repo = rig.repository()
    shim = rig.work / "shim/container"
    network = 'args=("$@")\nfor i in "${!args[@]}"; do [[ ${args[i]} != --network ]] || args[i+1]=default; done\n'
    mount = f'args=(run --volume {rig.work}:/mnt "${{@:2}}")\n'
    for change in (network, mount):
        shim.write_text(f'#!/bin/bash\n[[ $1 == run ]] || exec {box_rig.CONTAINER} "$@"\n'
                        f'{change}exec {box_rig.CONTAINER} "${{args[@]}}"\n')
        terminal = rig.terminal(repo)
        terminal.expect("refusing: the box has a network or a mount besides the socket", 60)
        assert terminal.wait() == (1, True)
        assert not rig.mine(), ("refused box left behind", rig.mine())


if __name__ == "__main__":
    box_rig.main([preflight, commit_comes_back, uncommitted_is_asked_and_open_finishes, side_branch_is_asked,
                  destroy_keeps_the_commits, closed_terminal_keeps_the_box, killed_script_keeps_the_box,
                  running_box_refuses_delete_and_open, signal_to_the_launcher_alone_stops_the_session,
                  failed_stop_or_delete_is_said, printed_commands_survive_a_space_in_the_path,
                  oversized_bundle_keeps_the_box, failed_import_keeps_the_box, broken_export_keeps_the_box,
                  taken_name_leaves_the_older_box_alone, dirty_submodule_is_asked, import_uses_no_user_settings,
                  unsupported_repositories_are_refused, unpacked_size_is_limited,
                  import_has_a_time_limit, sessions_do_not_mix, hostile_answers_are_asked_and_not_printed,
                  file_names_are_shown_harmless,
                  killed_filter_asks_and_leaves_a_usable_terminal, a_box_with_a_network_is_refused,
                  reset_that_blocks_still_ends_the_session, a_signal_during_run_leaves_no_running_box,
                  setup_failure_writes_no_raw_guest_bytes, open_refuses_a_planted_folder_or_lock,
                  a_job_that_commits_after_the_check_is_stopped_first])
