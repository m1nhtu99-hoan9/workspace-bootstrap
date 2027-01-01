import errno
import fcntl
import os
import re
import select
import signal
import struct
import subprocess
import sys
import termios
import time

RESET = (
    b"\x1b7\x1b[?1049l\x1b[?1049h\x1b[<8u\x1b[0m\x1b[?1049l\x1b[<8u"
    b"\x1b[r\x1b8\x1b[?1;12;1000;1002;1003;1004;1006;1015;1016;2004l"
    b"\x1b>\x1b[?7;25h\x1b[0 q\x1b[0m\x1b[?2026l"
)


def run(command, action, expected, env=None):
    master, slave = os.openpty()
    # macOS changes descriptor bookkeeping on first output; a real terminal already has output.
    os.write(slave, b".")
    os.read(master, 1)
    original = termios.tcgetattr(slave)
    original_flags = fcntl.fcntl(slave, fcntl.F_GETFL)
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 80, 0, 0))
    process = subprocess.Popen(command, stdin=slave, stdout=slave, stderr=slave, start_new_session=True, env=env)
    output = bytearray()

    def until(marker, seconds=4):
        end = time.monotonic() + seconds
        while marker not in output:
            assert time.monotonic() < end, ("missing marker", marker, bytes(output))
            if select.select([master], [], [], max(0, end - time.monotonic()))[0]:
                output.extend(os.read(master, 16384))
        return bytes(output)

    try:
        action(process, master, until)
        process.wait(timeout=5)
        while select.select([master], [], [], 0.05)[0]:
            try:
                data = os.read(master, 16384)
            except OSError as error:
                if error.errno == errno.EIO:
                    break
                raise
            if not data:
                break
            output.extend(data)
        assert process.returncode == expected, (process.returncode, bytes(output))
        restored = termios.tcgetattr(slave)
        # macOS sets PENDIN when canonical input resumes; PENDIN is kernel bookkeeping.
        restored[3] &= ~getattr(termios, "PENDIN", 0)
        original[3] &= ~getattr(termios, "PENDIN", 0)
        assert restored == original, "terminal attributes were not restored"
        assert fcntl.fcntl(slave, fcntl.F_GETFL) == original_flags, "terminal flags were not restored"
        assert RESET in output, "terminal display modes were not reset"
        for pid in re.findall(rb"ready pid=(\d+)", output):
            try:
                os.kill(int(pid), 0)
            except ProcessLookupError:
                continue
            raise AssertionError("child remained after the wrapper exited")
        return bytes(output)
    finally:
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=2)
            except subprocess.TimeoutExpired:
                children = subprocess.run(["pgrep", "-P", str(process.pid)], capture_output=True, text=True)
                for pid in children.stdout.split():
                    try:
                        os.killpg(int(pid), signal.SIGKILL)
                    except ProcessLookupError:
                        pass
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
        os.close(master)
        os.close(slave)


def main():
    mode, executable = sys.argv[1:]
    if mode == "panic":
        run([executable, "--exact", "tty::tests::panic_child", "--ignored", "--nocapture"], lambda p, m, until: until(b"about-to-panic"), 101)
        return
    if mode == "env":
        code = '''
import os
assert "UPSTREAM_TOKEN" not in os.environ
assert all(os.isatty(fd) for fd in range(3))
assert not any(os.isatty(fd) for fd in range(3, 256)), "child inherited an extra terminal descriptor"
print("environment-clean", flush=True)
'''
        run([executable, "tty", "--", sys.executable, "-u", "-c", code],
            lambda process, master, until: until(b"environment-clean"), 0,
            env=os.environ | {"UPSTREAM_TOKEN": "must-not-reach-child"})
        print("PTY: no upstream token or extra terminal descriptor in child")
        return
    master, slave = os.openpty()
    try:
        original = termios.tcgetattr(slave)
        failure = subprocess.run([executable, "tty", "--", "/does-not-exist"], stdin=slave, stdout=slave, stderr=subprocess.PIPE, timeout=2)
        assert failure.returncode == 2
        assert not select.select([master], [], [], 0.1)[0], "setup failure reset an untouched display"
        restored = termios.tcgetattr(slave)
        restored[3] &= ~getattr(termios, "PENDIN", 0)
        original[3] &= ~getattr(termios, "PENDIN", 0)
        assert restored == original
    finally:
        os.close(master)
        os.close(slave)
    reset = subprocess.run([executable, "reset"], capture_output=True, timeout=2)
    assert reset.returncode == 0 and reset.stdout == RESET and not reset.stderr
    read_fd, write_fd = os.pipe()
    os.close(read_fd)
    try:
        failure = subprocess.run([executable, "reset"], stdout=write_fd, stderr=subprocess.PIPE, timeout=2)
        assert failure.returncode != 0
    finally:
        os.close(write_fd)
    child = '''import os, signal, sys
signal.signal(signal.SIGINT, lambda *_: sys.exit(23))
signal.signal(signal.SIGWINCH, lambda *_: print("size=%dx%d" % (os.get_terminal_size().lines, os.get_terminal_size().columns), flush=True))
print("ready pid=%d" % os.getpid(), flush=True)
for line in sys.stdin:
    if line.strip() == "quit": sys.exit(7)
    print("typed=" + line.strip(), flush=True)
'''
    master, slave = os.openpty()
    try:
        settings = termios.tcgetattr(slave)
        settings[6][termios.VERASE] = b"\x17"
        termios.tcsetattr(slave, termios.TCSANOW, settings)
        code = "import termios; print('erase=%d' % termios.tcgetattr(0)[6][termios.VERASE][0], flush=True)"
        process = subprocess.Popen([executable, "tty", "--", sys.executable, "-c", code], stdin=slave, stdout=slave, stderr=slave, start_new_session=True)
        process.wait(timeout=3)
        assert b"erase=23" in os.read(master, 4096)
    finally:
        os.close(master)
        os.close(slave)
    command = [executable, "tty", "--", sys.executable, "-u", "-c", child]

    def normal(process, master, until):
        until(b"ready pid=")
        os.write(master, b"hello\n")
        until(b"typed=hello")
        fcntl.ioctl(master, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 100, 0, 0))
        os.kill(process.pid, signal.SIGWINCH)
        until(b"size=40x100")
        os.write(master, b"quit\n")

    run(command, normal, 7)
    child_pid = []
    def fail_after_start(process, master, until):
        child_pid.append(int(re.search(rb"ready pid=(\d+)", until(b"\r\n")).group(1)))
        raise RuntimeError("deliberate test failure")
    try:
        run(command, fail_after_start, 7)
    except RuntimeError:
        pass
    else:
        raise AssertionError("expected deliberate test failure")
    try:
        os.kill(child_pid[0], 0)
    except ProcessLookupError:
        pass
    else:
        raise AssertionError("child survived test failure cleanup")
    for sig in [signal.SIGTERM, signal.SIGHUP]:
        def stop(process, master, until, sig=sig):
            until(b"ready pid=")
            os.kill(process.pid, sig)
        run(command, stop, 128 + sig)

    def interrupt(process, master, until):
        until(b"ready pid=")
        os.write(master, b"\x03")
    run(command, interrupt, 23)

    def killed(process, master, until):
        data = until(b"\r\n")
        pid = int(data.split(b"ready pid=")[1].split()[0])
        os.kill(pid, signal.SIGKILL)
    run(command, killed, 137)
    for stdout in [subprocess.PIPE, subprocess.DEVNULL]:
        failure = subprocess.run([executable, "tty", "--", "true"], stdin=subprocess.DEVNULL, stdout=stdout, stderr=subprocess.PIPE, timeout=2)
        assert failure.returncode == 2
        assert b"terminal stdin and stdout" in failure.stderr
    master, slave = os.openpty()
    try:
        for stdin, stdout in [(slave, subprocess.DEVNULL), (subprocess.DEVNULL, slave)]:
            failure = subprocess.run([executable, "tty", "--", "true"], stdin=stdin, stdout=stdout, stderr=subprocess.PIPE, timeout=2)
            assert failure.returncode == 2 and b"terminal stdin and stdout" in failure.stderr
    finally:
        os.close(master)
        os.close(slave)
    print("PTY: input, resize, exit 7, TERM, HUP, child Ctrl-C, child KILL, non-terminal checks passed")


if __name__ == "__main__":
    main()
