"""Shared parts of walls.py and lifecycle.py: a fake gateway, a recording terminal, scratch
repositories and real boxes. Everything lives under /tmp and no login is read."""
from __future__ import annotations

import errno
import fcntl
import http.server
import json
import os
from pathlib import Path
import re
import select
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import termios
import threading
import time

ROOT = Path(__file__).resolve().parents[3]
AGENT_BOX = str(ROOT / "bin/agent-box")
CONTAINER = shutil.which("container")
TOKEN = "gateway-token-%s" % os.urandom(16).hex()
ANSWER = "FAKEGATEWAYANSWER"
CONTROLS = re.compile(rb"\x1b(?:\][^\x07\x1b]*(?:\x07|\x1b\\)|\[[0-?]*[ -/]*[@-~]|[ -/]*[0-~])")
# A stand-in agent: the test types the work of the session into a plain shell.
SHELL_AGENT = r"""printf '#!/bin/sh\necho AGENT-READY\nexec bash --norc --noprofile -i\n' >/usr/local/bin/omp"""


def image() -> str:
    folder = ROOT / "tools/box-guard/image"
    script = 'export LC_ALL=C && cd "$1" && shasum -a 256 -- * | shasum -a 256 | cut -c1-16'
    return "agent-box:" + subprocess.check_output(["bash", "-c", script, "-", str(folder)], text=True).strip()


def run(*command, check=True, **options) -> str:
    result = subprocess.run(command, capture_output=True, text=True, timeout=options.pop("timeout", 120), **options)
    if check and result.returncode:
        raise AssertionError(f"{command} failed: {result.stdout}{result.stderr}")
    return result.stdout


def boxes() -> dict:
    """Every box made by agent-box, by name."""
    listing = json.loads(run(CONTAINER, "list", "-a", "--format", "json"))
    return {item["configuration"]["id"]: item for item in listing
            if item["configuration"]["labels"].get("agent-box") == "1"}


def processes() -> str:
    return run("/bin/ps", "-axww", "-o", "pid=,ppid=,command=")


def until(condition, what, seconds=20):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if value := condition():
            return value
        time.sleep(0.2)
    raise AssertionError(f"timed out waiting for {what}")


class Gateway:
    """Answers like a model provider, in the two formats that the box's agents use."""

    def __init__(self):
        self.requests = []
        gateway = self

        class Handler(http.server.BaseHTTPRequestHandler):
            protocol_version = "HTTP/1.1"

            def log_message(self, *args):
                return

            def do_POST(self):
                body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
                gateway.requests.append((self.path, {k.lower(): v for k, v in self.headers.items()}, body))
                if self.headers.get("Authorization") != "Bearer " + TOKEN:
                    self.send_error(401)
                    return
                events = responses_events(body) if "responses" in self.path else messages_events(body)
                stream = body.get("stream")
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream" if stream else "application/json")
                self.send_header("Transfer-Encoding", "chunked")
                self.send_header("Connection", "close")
                self.end_headers()
                if stream:
                    parts = [f"event: {e['type']}\ndata: {json.dumps(e)}\n\n".encode() for e in events]
                else:
                    message = events[0]["message"] | {"content": [{"type": "text", "text": ANSWER}],
                                                      "stop_reason": "end_turn"}
                    parts = [json.dumps(message).encode()]
                for part in parts:
                    self.wfile.write(b"%x\r\n%s\r\n" % (len(part), part))
                    self.wfile.flush()
                    time.sleep(0.02)
                self.wfile.write(b"0\r\n\r\n")

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.server.daemon_threads = True
        self.address = "127.0.0.1:%d" % self.server.server_port
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

    def close(self):
        self.server.shutdown()
        self.server.server_close()


def messages_events(body):
    usage = {"input_tokens": 1, "output_tokens": 3}
    message = {"id": "msg_fake", "type": "message", "role": "assistant", "model": body.get("model", "fake"),
               "content": [], "stop_reason": None, "stop_sequence": None, "usage": usage}
    events = [{"type": "message_start", "message": message},
              {"type": "content_block_start", "index": 0, "content_block": {"type": "text", "text": ""}}]
    events += [{"type": "content_block_delta", "index": 0, "delta": {"type": "text_delta", "text": piece}}
               for piece in (ANSWER[:4], ANSWER[4:])]
    return events + [{"type": "content_block_stop", "index": 0},
                     {"type": "message_delta", "delta": {"stop_reason": "end_turn", "stop_sequence": None},
                      "usage": usage},
                     {"type": "message_stop"}]


def responses_events(body):
    item = {"id": "msg_fake", "type": "message", "role": "assistant", "status": "completed",
            "content": [{"type": "output_text", "text": ANSWER, "annotations": []}]}
    done = {"id": "resp_fake", "object": "response", "status": "completed", "model": body.get("model"),
            "output": [item], "usage": {"input_tokens": 1, "output_tokens": 3, "total_tokens": 4}}
    return [{"type": "response.created", "response": done | {"status": "in_progress", "output": []}},
            {"type": "response.output_item.added", "output_index": 0, "item": item | {"content": []}},
            {"type": "response.output_text.delta", "output_index": 0, "content_index": 0, "delta": ANSWER},
            {"type": "response.output_item.done", "output_index": 0, "item": item},
            {"type": "response.completed", "response": done}]


class Terminal:
    """A terminal that records instead of a real one: nothing reaches the screen or the clipboard.

    A small controller leads the session, as a login shell does, and reports the terminal
    settings before and after the command."""

    CONTROLLER = """
import fcntl, os, signal, subprocess, sys, termios
fcntl.ioctl(0, termios.TIOCSCTTY, 0)
def hang_up(*_):
    # A shell that loses its terminal passes the hang-up on to its job.
    signal.signal(signal.SIGHUP, lambda *_: None)
    if not os.environ.get("ABX_NO_FORWARD"):
        os.killpg(0, signal.SIGHUP)
signal.signal(signal.SIGHUP, hang_up)
signal.signal(signal.SIGINT, lambda *_: None)
def state():
    try:
        mode = termios.tcgetattr(0)
    except termios.error:
        return "gone"
    mode[3] &= ~termios.PENDIN
    return repr((mode, fcntl.fcntl(0, fcntl.F_GETFL) & os.O_NONBLOCK))
os.write(1, b".")
before = state()
code = subprocess.call(sys.argv[2:])
os.write(int(sys.argv[1]), ("%d %d" % (code, before == state())).encode())
if os.environ.get("ABX_LINGER"):
    # A login shell stays after its job dies, so no hang-up reaches what the job left running.
    signal.pause()
"""

    def __init__(self, command, cwd, env):
        self.master, slave = os.openpty()
        self.size(34, 110)
        self.output = bytearray()
        self.seen = 0
        self.result, report = os.pipe()
        self.process = subprocess.Popen(
            [sys.executable, "-I", "-c", self.CONTROLLER, str(report), *command], cwd=cwd, env=env,
            stdin=slave, stdout=slave, stderr=slave, pass_fds=(report,), start_new_session=True)
        os.close(slave)
        os.close(report)

    def size(self, rows, columns):
        fcntl.ioctl(self.master, termios.TIOCSWINSZ, struct.pack("HHHH", rows, columns, 0, 0))

    def pump(self, seconds=0.1):
        if self.master is None or not select.select([self.master], [], [], seconds)[0]:
            return
        try:
            self.output.extend(os.read(self.master, 65536))
        except OSError as error:
            if error.errno != errno.EIO:
                raise
            time.sleep(seconds)

    def expect(self, text: str, seconds=30):
        """Waits for text after the previous match; screen controls are ignored."""
        end = time.monotonic() + seconds
        while True:
            plain = CONTROLS.sub(b"", bytes(self.output))
            found = plain.find(text.encode(), self.seen)
            if found >= 0:
                self.seen = found + len(text)
                return
            if time.monotonic() > end or self.process.poll() is not None and not select.select([self.master], [], [], 0)[0]:
                raise AssertionError(f"no {text!r} on the terminal; tail: {plain[-1500:]!r}")
            self.pump()

    def type(self, line: str):
        os.write(self.master, line.encode() + b"\r")

    def command(self, line: str):
        """Runs one line in the shell in the box and waits until it ends."""
        self.type(line + "; echo done$((20+22))")
        self.expect("done42")

    def wait(self, seconds=60):
        """(exit status of the command, terminal settings restored)."""
        end = time.monotonic() + seconds
        while not select.select([self.result], [], [], 0)[0]:
            assert time.monotonic() < end, ("the command did not end", bytes(self.output[-1500:]))
            self.pump()
        code, restored = os.read(self.result, 32).split()
        # Drain what the terminal still holds, within the time limit: a controller that
        # reports its result but never exits must not hang the suite either.
        while True:
            assert time.monotonic() < end, "the terminal did not finish"
            if self.master is None:
                break
            if not select.select([self.master], [], [], 0)[0]:
                if self.process.poll() is not None:
                    break
                self.pump()
                continue
            try:
                data = os.read(self.master, 65536)
            except OSError as error:
                if error.errno != errno.EIO:
                    raise
                data = b""
            if not data:
                break
            self.output.extend(data)
        return int(code), restored == b"1"

    def hang_up(self):
        os.close(self.master)
        self.master = None

    def close(self):
        # Hang up first: the session leader cannot exit while its output is unread.
        if self.master is not None:
            self.hang_up()
        if self.process.poll() is None:
            try:
                os.killpg(self.process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            self.process.wait()
        os.close(self.result)


class Rig:
    def __init__(self):
        assert CONTAINER, "Apple container is missing"
        self.work = Path(tempfile.mkdtemp(prefix="abx-test.", dir="/tmp"))
        self.gateway = Gateway()
        self.terminals = []
        config = self.work / "gitconfig"
        config.write_text("[user]\n\tname = Owner\n\temail = owner@example.invalid\n[init]\n\tdefaultBranch = main\n")
        shim = self.work / "shim/container"
        shim.parent.mkdir()
        # Stands in front of `container` to plant hostile files as root in the new box.
        shim.write_text(f"""#!/bin/sh
[ -z "${{UPSTREAM_TOKEN:-}}" ] || {{ echo 'shim: a child inherited the token' >&2; exit 99; }}
if [ "$1" != run ] || [ -z "${{ABX_PLANT:-}}" ]; then exec {CONTAINER} "$@"; fi
{CONTAINER} "$@" || exit
while [ "$1" != --name ]; do shift; done
exec {CONTAINER} exec -u 0 "$2" sh -c "$ABX_PLANT" </dev/null >/dev/null
""")
        shim.chmod(0o755)
        self.env = {key: value for key, value in os.environ.items() if not key.startswith(("GIT_", "ABX_"))} | {
            "PATH": f"{shim.parent}:{os.environ['PATH']}", "TERM": "xterm-256color",
            "AGENT_BOX_UPSTREAM": self.gateway.address, "UPSTREAM_TOKEN": TOKEN,
            "GIT_CONFIG_GLOBAL": str(config), "GIT_CONFIG_NOSYSTEM": "1"}

    def git(self, repo, *arguments, check=True) -> str:
        return run("git", "-C", str(repo), *arguments, env=self.env, check=check)

    def repository(self, name="project") -> Path:
        repo = Path(tempfile.mkdtemp(prefix=name + ".", dir=self.work))
        self.git(repo, "init", "-q")
        (repo / "README.md").write_text("owner's project\n")
        self.git(repo, "add", "README.md")
        self.git(repo, "commit", "-qm", "base")
        return repo

    def terminal(self, repo, *arguments, plant=None, shell=()) -> Terminal:
        """`shell` switches on ABX_LINGER or ABX_NO_FORWARD in the stand-in login shell."""
        env = self.env | ({"ABX_PLANT": plant} if plant else {}) | dict.fromkeys(shell, "1")
        terminal = Terminal([AGENT_BOX, *arguments], str(repo), env)
        self.terminals.append(terminal)
        return terminal

    def mine(self, repo=None) -> dict:
        """The boxes made from this rig's repositories, or from one of them."""
        prefix = str(os.path.realpath(repo or self.work)).encode().hex()
        return {name: box for name, box in boxes().items()
                if box["configuration"]["labels"].get("abx.repo", "").startswith(prefix)}

    def box(self, repo) -> str:
        names = list(self.mine(repo))
        assert len(names) == 1, ("expected one box", names)
        return names[0]

    def session(self, repo, plant=SHELL_AGENT, shell=()):
        """A running session with the stand-in agent: (terminal, box name)."""
        terminal = self.terminal(repo, plant=plant, shell=shell)
        terminal.expect("AGENT-READY", 60)
        return terminal, self.box(repo)

    def state(self, name) -> str:
        box = boxes().get(name)
        return box["status"]["state"] if box else "absent"

    def gone(self, name):
        """Nothing of a finished session may stay."""
        folder = "/tmp/abx." + name.removeprefix("abx-")
        assert self.state(name) == "absent", ("box left behind", name)
        until(lambda: folder not in processes() and name not in processes(), "no process of the session", 5)
        assert not os.path.exists(folder), ("session folder left behind", os.listdir(folder))
        assert not os.path.exists(folder + ".lock"), "lock file left behind"
        assert not list(Path("/tmp").glob(f"abx-stage.{name}.*")), "import stage left behind"

    def close(self):
        for terminal in self.terminals:
            terminal.close()
        for name in self.mine():
            run(CONTAINER, "delete", "--force", name, check=False)
            shutil.rmtree("/tmp/abx." + name.removeprefix("abx-"), ignore_errors=True)
            Path("/tmp/abx." + name.removeprefix("abx-") + ".lock").unlink(missing_ok=True)
        self.gateway.close()
        shutil.rmtree(self.work, ignore_errors=True)


def main(tests):
    """Runs the named tests, or all. A failing test does not stop the others."""
    wanted = sys.argv[1:] or [test.__name__ for test in tests]
    unknown = set(wanted) - {test.__name__ for test in tests}
    assert not unknown, f"unknown tests: {unknown}"
    failed, started = [], time.monotonic()
    for test in tests:
        if test.__name__ not in wanted:
            continue
        rig, began = Rig(), time.monotonic()
        try:
            note = test(rig)
            print(f"PASS {test.__name__} ({time.monotonic() - began:.1f}s){': ' + note if note else ''}", flush=True)
        except Exception as error:
            failed.append(test.__name__)
            print(f"FAIL {test.__name__} ({time.monotonic() - began:.1f}s): {error}"[:2500], flush=True)
        finally:
            rig.close()
    print(f"{len(wanted) - len(failed)} passed, {len(failed)} failed in {time.monotonic() - started:.0f}s")
    sys.exit(1 if failed else 0)
