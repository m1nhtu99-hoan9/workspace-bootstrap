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
import threading
import time

PAYLOAD_SIZE = 200 * 1024
PATTERN = b"0123456789abcdefghijklmnopqrstuvwxyz"
PAYLOAD = (PATTERN * (PAYLOAD_SIZE // len(PATTERN) + 1))[:PAYLOAD_SIZE]


class Terminal:
    def __init__(self, executable, direction):
        self.master, self.slave = os.openpty()
        # Warm the descriptor before snapshotting flags; macOS changes flags on first output.
        os.write(self.slave, b".")
        os.read(self.master, 1)
        self.original = termios.tcgetattr(self.slave)
        self.flags = fcntl.fcntl(self.slave, fcntl.F_GETFL)
        fcntl.ioctl(self.slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 80, 0, 0))
        fcntl.fcntl(self.master, fcntl.F_SETFL, os.O_NONBLOCK)
        self.output = bytearray()
        self.stop_writer = threading.Event()
        self.writer = None
        self.writer_error = None
        self.child_pid = None
        code = '''import os, sys, time, tty
tty.setraw(0)
os.write(1, ("ready pid=%d\\n" % os.getpid()).encode())
def emit(data):
    while data:
        count = os.write(1, data)
        data = data[count:]
if sys.argv[1] == "paste":
    emit(b"PRELUDE-BEGIN" + b"p" * (200 * 1024) + b"PRELUDE-END")
    time.sleep(7)
    received = bytearray()
    while len(received) < 200 * 1024:
        data = os.read(0, 200 * 1024 - len(received))
        if not data: sys.exit(4)
        received.extend(data)
    emit(b"ECHO-BEGIN" + received + b"ECHO-END")
else:
    pattern = b"0123456789abcdefghijklmnopqrstuvwxyz"
    payload = (pattern * (200 * 1024 // len(pattern) + 1))[:200 * 1024]
    emit(b"FLOOD-BEGIN" + payload + b"FLOOD-END")
sys.exit(17)
'''
        self.process = subprocess.Popen(
            [executable, "tty", "--", sys.executable, "-u", "-c", code, direction],
            stdin=self.slave, stdout=self.slave, stderr=self.slave, start_new_session=True,
        )
        try:
            self.until(b"\n", 4)
            self.child_pid = int(re.search(rb"ready pid=(\d+)", self.output).group(1))
        except BaseException:
            self.close()
            raise

    def read_once(self, timeout):
        if not select.select([self.master], [], [], timeout)[0]:
            return
        try:
            data = os.read(self.master, 65536)
        except OSError as error:
            if error.errno in (errno.EAGAIN, errno.EIO):
                return
            raise
        self.output.extend(data)

    def until(self, marker, seconds):
        deadline = time.monotonic() + seconds
        while marker not in self.output:
            assert time.monotonic() < deadline, ("missing output", marker, self.process.poll())
            self.read_once(min(0.1, max(0, deadline - time.monotonic())))
        return bytes(self.output)

    def paste(self):
        def write():
            offset = 0
            try:
                while offset < len(PAYLOAD) and not self.stop_writer.is_set():
                    if not select.select([], [self.master], [], 0.05)[1]:
                        continue
                    try:
                        offset += os.write(self.master, PAYLOAD[offset:])
                    except BlockingIOError:
                        continue
            except OSError as error:
                self.writer_error = error
        self.writer = threading.Thread(target=write, daemon=True)
        self.writer.start()

    def restored(self):
        restored = termios.tcgetattr(self.slave)
        # macOS sets PENDIN when canonical input resumes; the flag is kernel bookkeeping.
        restored[3] &= ~getattr(termios, "PENDIN", 0)
        self.original[3] &= ~getattr(termios, "PENDIN", 0)
        assert restored == self.original, "terminal attributes were not restored"
        assert fcntl.fcntl(self.slave, fcntl.F_GETFL) == self.flags, "terminal flags were not restored"
        try:
            os.kill(self.child_pid, 0)
        except ProcessLookupError:
            return
        raise AssertionError("child remained after wrapper exit")

    def finish(self, marker):
        self.until(marker + b"-END", 8)
        self.process.wait(timeout=2)
        assert self.process.returncode == 17
        received = bytes(self.output).split(marker + b"-BEGIN", 1)[1].split(marker + b"-END", 1)[0]
        assert received == PAYLOAD, "the relay lost or reordered bytes"
        self.restored()
        if self.writer:
            self.writer.join(timeout=1)
            assert not self.writer.is_alive() and self.writer_error is None

    def close(self):
        self.stop_writer.set()
        if self.process.poll() is None:
            self.process.terminate()
            try:
                self.process.wait(timeout=1)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()
        if self.writer:
            self.writer.join(timeout=1)
        if self.child_pid is not None:
            try:
                os.killpg(self.child_pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
        os.close(self.master)
        os.close(self.slave)


def main():
    mode, executable = sys.argv[1:]
    if mode == "paste":
        terminal = Terminal(executable, "paste")
        try:
            terminal.paste()
            terminal.until(b"PRELUDE-END", 4)
            time.sleep(6)
            assert terminal.process.poll() is None, "a busy child ended the session"
            terminal.finish(b"ECHO")
        finally:
            terminal.close()
        print("PTY: 200 KiB paste survives a seven-second child stall, exact echo preserved")
    elif mode == "output":
        terminal = Terminal(executable, "output")
        try:
            time.sleep(7)
            assert terminal.process.poll() is None, "a paused terminal ended the session"
            terminal.finish(b"FLOOD")
        finally:
            terminal.close()
        print("PTY: seven-second output pause survives, exact 200 KiB output preserved")
    elif mode == "signals":
        for direction in ("paste", "output"):
            for stop in (signal.SIGTERM, signal.SIGHUP):
                terminal = Terminal(executable, direction)
                try:
                    if direction == "paste":
                        terminal.paste()
                    time.sleep(0.3)
                    terminal.stop_writer.set()
                    started = time.monotonic()
                    os.kill(terminal.process.pid, stop)
                    terminal.process.wait(timeout=0.9)
                    elapsed = time.monotonic() - started
                    assert elapsed < 1 and terminal.process.returncode == 128 + stop
                    terminal.restored()
                    print("PTY: %s signal %d exits/restores in %.3f s" % (direction, stop, elapsed))
                finally:
                    terminal.close()
    else:
        raise ValueError("unknown PTY test mode")


if __name__ == "__main__":
    main()
