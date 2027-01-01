#!/usr/bin/env python3
"""Life cycle of a session: what comes back, what is asked, and what stays.

Usage: tools/box-guard/tests/lifecycle.py [TEST ...]
Needs the built box-guard, the image and `container system start`.
"""
import os
import signal
import subprocess
import time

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
    assert f"log -p --stat {base.strip()}..{ref}".encode() in terminal.output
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


def destroy_removes_the_box(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("echo half >half.txt")
    terminal.type("exit")
    terminal.expect("or keep it (k)?")
    terminal.type("d")
    assert terminal.wait() == (0, True)
    assert not rig.git(repo, "for-each-ref", "refs/sandboxes")
    rig.gone(name)


def closed_terminal_keeps_the_box(rig):
    for at_question in (False, True):
        repo = rig.repository()
        terminal, name = rig.session(repo)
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
    terminal, name = rig.session(repo, linger=True)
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


def oversized_bundle_keeps_the_box(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("head -c 105000000 /dev/urandom >big && git add big && git commit -qm big")
    terminal.type("exit")
    terminal.expect("no complete bundle", 90)
    assert terminal.wait() == (1, True)
    assert rig.state(name) == "stopped" and f"agent-box open {name}".encode() in terminal.output
    assert not os.path.exists("/tmp/abx." + name.removeprefix("abx-"))
    assert not rig.git(repo, "for-each-ref", "refs/sandboxes")


def failed_import_keeps_the_bundle(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    # A commit with a broken author line: the box accepts it, fsck on the Mac does not.
    terminal.command("printf 'tree %s\\nparent %s\\nauthor x\\ncommitter x\\n\\nbad\\n' "
                     "$(git rev-parse HEAD^{tree} HEAD) >/tmp/c && "
                     "git update-ref HEAD $(git hash-object -t commit -w --literally /tmp/c)")
    terminal.type("exit")
    terminal.expect("import failed. The bundle stays:")
    assert terminal.wait() == (1, True)
    bundle = "/tmp/abx.%s/out.bundle" % name.removeprefix("abx-")
    assert os.path.getsize(bundle) > 0 and bundle.encode() in terminal.output
    assert rig.state(name) == "absent" and not rig.git(repo, "for-each-ref", "refs/sandboxes")
    os.remove(bundle)
    os.rmdir(os.path.dirname(bundle))


def unpacked_size_is_limited(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("head -c 450000000 /dev/zero >zeros && git add zeros && git commit -qm zeros")
    terminal.type("exit")
    terminal.expect("bytes unpacked, the limit is", 120)
    terminal.expect("import failed")
    assert terminal.wait()[0] == 1 and not rig.git(repo, "for-each-ref", "refs/sandboxes")
    folder = "/tmp/abx." + name.removeprefix("abx-")
    os.remove(folder + "/out.bundle")
    os.rmdir(folder)


def sessions_do_not_mix(rig):
    one, two = rig.repository("one"), rig.repository("two")
    first, a = rig.session(one)
    second, b = rig.session(two)
    assert a != b and b"leftover" not in second.output, "a running session was called a leftover"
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


def killed_filter_leaves_a_usable_terminal(rig):
    repo = rig.repository()
    terminal, name = rig.session(repo)
    terminal.command("printf '\\033[?1049h\\033[?1000h'")
    line = next(l for l in processes().splitlines() if "box-guard tty -- container exec" in l and name in l)
    began = len(terminal.output)
    os.kill(int(line.split()[0]), signal.SIGKILL)
    assert terminal.wait() == (0, True), "terminal settings or descriptor flags stayed changed"
    assert b"\x1b[?1015;1016;1047;1048;1049;2004;2026l" in terminal.output[began:], "screen modes not reset"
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
                  destroy_removes_the_box, closed_terminal_keeps_the_box, killed_script_keeps_the_box,
                  oversized_bundle_keeps_the_box, failed_import_keeps_the_bundle, unpacked_size_is_limited,
                  sessions_do_not_mix, hostile_answers_are_asked_and_not_printed, file_names_are_shown_harmless,
                  killed_filter_leaves_a_usable_terminal, a_box_with_a_network_is_refused])
