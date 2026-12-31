import contextlib
import http.server
import json
import os
from pathlib import Path
import socket
import stat
import subprocess
import sys
import tempfile
import threading
import time

BINARY = sys.argv[1]
TOKEN = "runtime-test-credential"
ENV = {k: v for k, v in os.environ.items() if k != "UPSTREAM_TOKEN"} | {"UPSTREAM_TOKEN": TOKEN}


@contextlib.contextmanager
def broker(folder, upstream):
    path = Path(folder) / "broker.sock"
    process = subprocess.Popen([BINARY, "broker", str(path), upstream], env=ENV, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        deadline = time.monotonic() + 2
        while not path.is_socket():
            assert process.poll() is None, "broker exited before binding"
            assert time.monotonic() < deadline, "broker did not bind"
            time.sleep(0.01)
        yield path, process
    finally:
        process.terminate()
        process.communicate(timeout=2)
        path.unlink(missing_ok=True)


def connect(path):
    connection = socket.socket(socket.AF_UNIX)
    connection.settimeout(7)
    connection.connect(str(path))
    return connection


def receive(connection):
    result = bytearray()
    while chunk := connection.recv(8192):
        result.extend(chunk)
    return bytes(result)


def main():
    with tempfile.TemporaryDirectory(prefix="box-guard-runtime-") as folder:
        path = str(Path(folder) / "broker.sock")
        invalid = [([], ENV), ([path, "8.8.8.8:80"], ENV), ([path, "localhost:80"], ENV), ([path, "127.0.0.1:0"], ENV), ([path, "127.0.0.1:9", "cookie"], ENV), ([path, "127.0.0.1:9"], ENV | {"UPSTREAM_TOKEN": ""}), ([path, "127.0.0.1:9"], {k: v for k, v in ENV.items() if k != "UPSTREAM_TOKEN"}), ([path, "127.0.0.1:9"], ENV | {"UPSTREAM_TOKEN": "bad\r\nheader"})]
        for args, env in invalid:
            result = subprocess.run([BINARY, "broker", *args], env=env, capture_output=True, timeout=2)
            assert result.returncode == 2
            assert TOKEN.encode() not in result.stdout + result.stderr
            assert not Path(path).exists()
        os.chmod(folder, 0o755)
        result = subprocess.run([BINARY, "broker", path, "127.0.0.1:9"], env=ENV, capture_output=True, timeout=2)
        assert result.returncode == 2 and b"0700" in result.stderr
        os.chmod(folder, 0o700)
        with broker(folder, "127.0.0.1:9") as (path, process):
            assert stat.S_IMODE(path.stat().st_mode) == 0o600
            sockets = [connect(path) for _ in range(16)]
            for _ in range(64):
                disconnected = connect(path)
                disconnected.close()
            with connect(path) as excess:
                assert receive(excess).startswith(b"HTTP/1.1 503")
            assert process.poll() is None
            for connection in sockets:
                connection.shutdown(socket.SHUT_WR)
                assert receive(connection).startswith(b"HTTP/1.1 400")
                connection.close()
            with connect(path) as idle:
                start = time.monotonic()
                idle.sendall(b"POST ")
                assert receive(idle).startswith(b"HTTP/1.1 408")
                assert 4 <= time.monotonic() - start <= 7
            with connect(path) as after:
                after.sendall(b"POST /v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n")
                assert receive(after).startswith(b"HTTP/1.1 502")
            assert process.poll() is None
        with socket.create_server(("127.0.0.1", 0)) as upstream:
            address = "127.0.0.1:%d" % upstream.getsockname()[1]
            def upstream_lifecycle():
                for index in range(3):
                    connection, _ = upstream.accept()
                    with connection:
                        head = bytearray()
                        while not head.endswith(b"\r\n\r\n"):
                            head.extend(connection.recv(1))
                        if index == 0:
                            continue
                        connection.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 9\r\n\r\npart" if index == 1 else b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok")
            thread = threading.Thread(target=upstream_lifecycle, daemon=True)
            thread.start()
            with broker(folder, address) as (path, process):
                broken = connect(path)
                broken.sendall(b"POST /v1/messages HTTP/1.1\r\nContent-Length: 10\r\n\r\nab")
                broken.close()
                for index in range(3):
                    with connect(path) as connection:
                        connection.sendall(b"POST /v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n")
                        response = receive(connection)
                    if index == 0:
                        assert response.startswith(b"HTTP/1.1 502")
                    elif index == 1:
                        assert response.startswith(b"HTTP/1.1 200") and response.endswith(b"part") and response.count(b"HTTP/1.1") == 1
                    else:
                        assert response.startswith(b"HTTP/1.1 200") and response.endswith(b"ok")
                assert process.poll() is None
            thread.join(timeout=2)
            assert not thread.is_alive()
        records = []

        class Gateway(http.server.BaseHTTPRequestHandler):
            protocol_version = "HTTP/1.1"
            def log_message(self, *args):
                return
            def do_POST(self):
                payload = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
                records.append((self.path, payload, self.headers))
                assert self.headers["Authorization"] == "Bearer " + TOKEN
                assert self.headers.get("x-api-key") is None
                assert self.headers.get("Connection") == "close"
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream")
                self.send_header("Content-Length", "14")
                self.end_headers()
                self.wfile.write(b"data: answer\n\n")

        gateway = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Gateway)
        thread = threading.Thread(target=gateway.serve_forever, daemon=True)
        thread.start()
        try:
            result = subprocess.run(["bash", "tests/gateway.sh"], env=ENV | {"BOX_GUARD_BIN": BINARY, "GATEWAY_UPSTREAM": "127.0.0.1:%d" % gateway.server_port, "GATEWAY_OTHER_MODEL": "test-other", "GATEWAY_CLAUDE_MODEL": "test-claude"}, capture_output=True, timeout=4)
            assert result.returncode == 0, (result.returncode, result.stdout, result.stderr)
            assert [(p, v["model"]) for p, v, _ in records] == [("/v1/responses", "test-other"), ("/v1/messages?beta=true", "test-claude")]
            assert all(v["stream"] for _, v, _ in records)
        finally:
            gateway.shutdown()
            gateway.server_close()
            thread.join()
        missing = subprocess.run(["bash", "tests/gateway.sh"], env={k: v for k, v in ENV.items() if k not in {"UPSTREAM_TOKEN", "GATEWAY_UPSTREAM", "GATEWAY_OTHER_MODEL", "GATEWAY_CLAUDE_MODEL"}}, capture_output=True, timeout=2)
        assert missing.returncode == 3 and len(missing.stderr.splitlines()) == 1
    print("Broker: startup refusal, private socket, concurrency, idle timeout, recovery, fake gateway, missing login checks passed")


if __name__ == "__main__":
    main()
