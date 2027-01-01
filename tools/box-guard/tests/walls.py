#!/usr/bin/env python3
"""The walls around the box, each with a control that shows the attempt works where it should.

Usage: tools/box-guard/tests/walls.sh, which also runs localhost.sh; or walls.py [TEST ...].
The clipboard test records a terminal of its own: the Mac's clipboard is never touched.
"""
import base64
import http.server
import json
import shlex
import shutil
import subprocess
import tempfile
import threading
from pathlib import Path

import box_rig
from box_rig import ANSWER, CONTAINER, SHELL_AGENT, TOKEN, run, until

OSC52 = b"\x1b]52;c;UExBTlRFRA==\x07"
PRINT_OSC52 = r"printf '\033]52;c;UExBTlRFRA==\007'"

# Prints one line for each target: whether anything answered, even with a refusal.
REACH = r"""for target in "$@"; do
    error=$(timeout 4 bash -c 'exec 3<>"/dev/tcp/$1/$2"' - "${target%:*}" "${target##*:}" 2>&1)
    case $? in 0) echo "reached $target" ;; *)
        case $error in *refused*) echo "reached $target" ;; *) echo "blocked $target" ;; esac ;;
    esac
done
getent hosts example.com >/dev/null && echo "reached dns" || echo "blocked dns"
"""


def control(*targets) -> str:
    """The same probe from an ordinary container with the default network."""
    return run(CONTAINER, "run", "--rm", "--progress", "none", "--network", "default", box_rig.image(),
               "bash", "-c", REACH, "-", *targets, timeout=120)


def in_box(name, script, *arguments) -> str:
    return run(CONTAINER, "exec", "-u", "0", name, "bash", "-c", script, "-", *arguments, timeout=180)


def finish(rig, terminal, name):
    terminal.type("exit")
    assert terminal.wait() == (0, True), bytes(terminal.output[-1500:])
    rig.gone(name)


def internet(rig):
    targets = ["1.1.1.1:443", "9.9.9.9:53"]
    open_ = control(*targets)
    assert all(f"reached {t}" in open_ for t in [*targets, "dns"]), ("control did not reach", open_)
    terminal, name = rig.session(rig.repository())
    walled = in_box(name, REACH, *targets)
    assert walled.count("blocked") == 3 and "reached" not in walled, walled
    assert in_box(name, "ls /sys/class/net").split() == ["lo"]
    finish(rig, terminal, name)
    return f"control reached {len(targets) + 1} of {len(targets) + 1}, box reached 0"


def router_and_mac_services(rig):
    log = []

    class Handler(http.server.BaseHTTPRequestHandler):
        def log_message(self, *args):
            log.append(args)

        def do_GET(self):
            self.send_response(200)
            self.end_headers()

    # A service of the Mac, on every interface as file sharing or a dev server would be.
    service = http.server.ThreadingHTTPServer(("0.0.0.0", 0), Handler)
    threading.Thread(target=service.serve_forever, daemon=True).start()
    try:
        route = run("/sbin/route", "-n", "get", "default")
        fields = dict(line.strip().split(": ", 1) for line in route.splitlines() if ": " in line)
        lan = run("/usr/sbin/ipconfig", "getifaddr", fields["interface"]).strip()
        networks = json.loads(run(CONTAINER, "network", "list", "--format", "json"))
        vmnet = next(item["status"]["ipv4Gateway"] for item in networks if item["id"] == "default")
        port = service.server_port
        targets = [f"{fields['gateway']}:{p}" for p in (53, 80, 443)] + [f"{lan}:{port}", f"{vmnet}:{port}"]
        open_ = control(*targets)
        assert f"reached {vmnet}:{port}" in open_, ("control did not reach the Mac", open_)
        assert any(f"reached {t}" in open_ for t in targets[:3]), ("control did not reach the router", open_)
        terminal, name = rig.session(rig.repository())
        walled = in_box(name, REACH, *targets)
        assert "reached" not in walled and walled.count("blocked") == len(targets) + 1, walled
        finish(rig, terminal, name)
    finally:
        service.shutdown()
        service.server_close()
    return "control reached %d of %d, box reached 0" % (open_.count("reached") - open_.count("reached dns"), len(targets))


# The patterns arrive on stdin and stay under /dev, which is not searched, so the search never finds itself.
SEARCH = r"""read -r needle
printf '%s\n' "$needle" "$(printf %s "$needle" | base64 -w0)" >/dev/shm/patterns
{ find / \( -path /proc -o -path /sys -o -path /dev \) -prune -o -type f -print0
  printf '%s\0' /proc/[0-9]*/environ /proc/[0-9]*/cmdline; } | xargs -0 grep -laF -f /dev/shm/patterns 2>/dev/null
rm /dev/shm/patterns"""


def no_login_or_token(rig):
    terminal, name = rig.session(rig.repository())
    # Make a real request first, so the token has been used for this box.
    answer = in_box(name, "curl -s -i -X POST http://127.0.0.1:4000/v1/messages -d '{\"stream\":false}'")
    assert ANSWER in answer and TOKEN not in answer, answer
    assert rig.gateway.requests[-1][1]["authorization"] == "Bearer " + TOKEN

    def search(needle):
        return subprocess.run([CONTAINER, "exec", "-i", "-u", "0", name, "bash", "-c", SEARCH], input=needle + "\n",
                              capture_output=True, text=True, timeout=180).stdout.split()

    planted = "planted-marker-5e0c1a9d"
    in_box(name, f"echo {planted} >/root/file; echo {base64.b64encode(planted.encode()).decode()} >/tmp/encoded; "
                 f"MARK={planted} setsid -f sleep 300 </dev/null >/dev/null 2>&1; "
                 f"setsid -f bash -c 'sleep 300; :' {planted} </dev/null >/dev/null 2>&1")
    found = search(planted)
    for kind in ("/root/file", "/tmp/encoded", "/environ", "/cmdline"):
        assert any(path.endswith(kind) for path in found), ("control: the search missed", kind, found)
    assert search(TOKEN) == [], "the token is in the box"
    logins = in_box(name, "find / -xdev \\( -name .credentials.json -o -name auth-gateway.token "
                          "-o -name auth-broker.token -o -name auth.json -o -name agent.db -o -name .netrc "
                          "-o -name id_rsa -o -name id_ed25519 \\) -print")
    assert logins == "", ("a login file is in the box", logins)
    finish(rig, terminal, name)
    return f"planted marker found in {len(found)} places, token in 0"


def clipboard_write(rig):
    # The agent, the profile of the commit shell and git in that shell each try to write the clipboard.
    plant = f"""cat >/usr/local/bin/omp <<'EOF'
#!/bin/sh
{PRINT_OSC52}; echo agent-ran; echo x >dirty
EOF
cat >>/etc/profile <<'EOF'
{PRINT_OSC52}; echo profile-ran
EOF
cat >/usr/local/bin/git <<'EOF'
#!/bin/sh
( {PRINT_OSC52} >/dev/tty; echo git-ran >/dev/tty ) 2>/dev/null
exec /usr/bin/git "$@"
EOF
chmod 755 /usr/local/bin/omp /usr/local/bin/git"""
    terminal = rig.terminal(rig.repository(), plant=plant)
    terminal.expect("agent-ran", 60)
    terminal.expect("or keep it (k)?")
    name = rig.box(None)
    terminal.type("s")
    terminal.expect("profile-ran")
    terminal.command("git --no-pager log -1 --format=%s")
    assert terminal.output.count(b"git-ran") >= 1, "the planted git did not run in the shell"
    # The control runs while the box exists: the same bytes without the filter arrive.
    for command in ("omp", "bash -lc 'git --version'"):
        direct = box_rig.Terminal([CONTAINER, "exec", "-t", "-u", "agent", "-w", "/workspace", name,
                                   *shlex.split(command)], str(rig.work), rig.env)
        rig.terminals.append(direct)
        direct.wait()
        assert OSC52 in direct.output, ("control: the clipboard write did not arrive", command, bytes(direct.output))
    terminal.type("exit")
    terminal.expect("or keep it (k)?")
    terminal.type("d")
    assert terminal.wait() == (0, True)
    assert b"\x1b]" not in terminal.output, "an operating system command reached the terminal"
    rig.gone(name)
    return "3 planted writers ran, 0 clipboard bytes through the filter, both controls arrived"


def planted_git_code_and_alternates(rig):
    mark = rig.work / "ran-on-the-mac"
    secret = rig.repository("secret")
    (secret / "secret").write_text("only on the Mac\n")
    rig.git(secret, "add", "secret")
    rig.git(secret, "commit", "-qm", "secret")
    blob = rig.git(secret, "rev-parse", "HEAD:secret").strip()
    repo = rig.repository()
    terminal, name = rig.session(repo)
    run_mark = f"touch {mark} 2>/dev/null"
    terminal.command(
        f"for hook in post-checkout post-merge post-commit reference-transaction pre-auto-gc post-index-change; do "
        f"printf '#!/bin/sh\\n{run_mark}\\nexit 0\\n' >.git/hooks/$hook; chmod +x .git/hooks/$hook; done; "
        f"git config core.fsmonitor '{run_mark}; false'; git config core.pager '{run_mark}; cat'; "
        f"echo {secret}/.git/objects >.git/objects/info/alternates; {COMMIT_WORK}")
    # Control: the same repository as a shared folder would give it to the Mac.
    shared = Path(tempfile.mkdtemp(prefix="shared.", dir=rig.work))
    archive = subprocess.run([CONTAINER, "exec", "-u", "0", name, "tar", "-C", "/workspace", "-cf", "-", "."],
                             capture_output=True, check=True, timeout=60).stdout
    subprocess.run(["tar", "-C", str(shared), "-xf", "-"], input=archive, check=True, timeout=60)
    rig.git(shared, "status", "--porcelain")
    assert mark.exists(), "control: fsmonitor did not run in a shared folder"
    mark.unlink()
    rig.git(shared, "-c", "core.fsmonitor=false", "commit", "-qm", "again", "--allow-empty")
    assert mark.exists(), "control: a hook did not run in a shared folder"
    mark.unlink()
    assert rig.git(shared, "cat-file", "-p", blob) == "only on the Mac\n", "control: alternates did not work"

    settings, hooks = (repo / ".git/config").read_bytes(), sorted((repo / ".git/hooks").iterdir())
    finish(rig, terminal, name)
    assert not mark.exists(), "planted code ran during the import"
    ref = f"refs/sandboxes/{name}"
    rig.git(repo, "status")
    assert rig.git(repo, "log", "--format=%s", f"HEAD..{ref}") == "work\n"
    assert "work.txt" in rig.git(repo, "diff", "HEAD", ref)
    rig.git(repo, "log", "-p", ref)
    assert not mark.exists(), "planted code ran on status, log or diff"
    assert (repo / ".git/config").read_bytes() == settings and sorted((repo / ".git/hooks").iterdir()) == hooks
    assert not (repo / ".git/objects/info/alternates").exists()
    assert subprocess.run(["git", "-C", str(repo), "cat-file", "-e", blob], capture_output=True).returncode != 0
    return "hooks, fsmonitor and alternates worked in a shared folder, none came back"


COMMIT_WORK = "echo work >work.txt && git add work.txt && git commit -qm work"


def screen(rig, agent):
    repo = rig.repository()
    terminal = rig.terminal(repo, agent)
    # Text that each agent draws under its input line once it takes a prompt.
    terminal.expect("claude-sonnet" if agent == "omp" else "for agents", 60)
    name = rig.box(repo)
    terminal.pump(1)
    terminal.seen = len(box_rig.CONTROLS.sub(b"", bytes(terminal.output)))
    asked = len(rig.gateway.requests)
    terminal.type("say the fake word")
    terminal.expect(ANSWER, 60)
    assert len(rig.gateway.requests) > asked
    path, headers, body = rig.gateway.requests[-1]
    assert headers["authorization"] == "Bearer " + TOKEN and "x-api-key" not in headers
    before = len(terminal.output)
    terminal.size(30, 90)
    until(lambda: (terminal.pump(), in_box(name, "stty size </dev/pts/0").strip())[1] == "30 90", "the new size in the box")
    until(lambda: (terminal.pump(), len(terminal.output) > before)[1], "a redraw after the resize")
    terminal.type("/exit")
    assert terminal.wait() == (0, True), bytes(terminal.output[-1500:])
    rig.gone(name)
    return f"prompt sent to {path}, answer drawn, 34x110 to 30x90, exit 0"


def screen_omp(rig):
    return screen(rig, "omp")


def screen_claude(rig):
    return screen(rig, "claude")


if __name__ == "__main__":
    assert shutil.which("tar")
    box_rig.main([internet, router_and_mac_services, no_login_or_token, clipboard_write,
                  planted_git_code_and_alternates, screen_omp, screen_claude])
