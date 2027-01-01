import contextlib
import http.client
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
            replies = [
                (b"", 502, b"", False, "0"),
                (b"200 OK\r\nContent-Length: 9\r\n\r\npart", 200, b"part", True, "9"),
                (b"200 OK\r\nTransfer-Encoding: chunked\r\n\r\n4\r\npart\r\n", 200, b"part", True, None),
                (b"200 OK\r\nTransfer-Encoding: chunked\r\n\r\n4\r\npart\r\n4000001\r\n", 200, b"part", True, None),
                (b"200 OK\r\n\r\nok", 200, b"ok", False, None),
                (b"200 OK\r\nContent-Length: 2\r\n\r\nok", 200, b"ok", False, "2"),
                (b"204 No Content\r\n\r\n", 204, b"", False, None),
                (b"304 Not Modified\r\nContent-Length: 2\r\n\r\n", 304, b"", False, "2"),
            ]

            def upstream_lifecycle():
                for wire, *_ in replies:
                    connection, _ = upstream.accept()
                    with connection, connection.makefile("rb") as stream:
                        connection.settimeout(2)
                        while stream.readline() not in (b"\r\n", b""):
                            pass
                        if wire:
                            connection.sendall(b"HTTP/1.1 " + wire)
            thread = threading.Thread(target=upstream_lifecycle, daemon=True)
            thread.start()
            with broker(folder, address) as (path, process):
                broken = connect(path)
                broken.sendall(b"POST /v1/messages HTTP/1.1\r\nContent-Length: 10\r\n\r\nab")
                broken.close()
                for _, status, expected, cut, length in replies:
                    with connect(path) as connection, http.client.HTTPResponse(connection) as response:
                        connection.sendall(b"POST /v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n")
                        response.begin()
                        assert response.status == status
                        assert response.getheader("Content-Length") == length
                        assert response.chunked == (status == 200 and length is None)
                        try:
                            actual = response.read()
                        except http.client.IncompleteRead as error:
                            assert cut and error.partial == expected, error
                        else:
                            assert not cut and actual == expected, (cut, actual)
                assert process.poll() is None
            thread.join(timeout=2)
            assert not thread.is_alive()
        records = []
        mode = ["success"]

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
                event = b"response.completed" if self.path == "/v1/responses" else b"message_stop"
                target = "responses" if self.path == "/v1/responses" else "messages"
                if mode[0] == "error-" + target:
                    event = b"error"
                if mode[0] == "incomplete" and target == "responses":
                    event = b"response.incomplete"
                data = b"event: " + event + b"\ndata: {}\n\n"
                self.send_header("Content-Length", str(len(data) + (10 if mode[0] == "truncated-" + target else 0)))
                self.end_headers()
                self.wfile.write(data)
                self.close_connection = True

        gateway = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Gateway)
        thread = threading.Thread(target=gateway.serve_forever, daemon=True)
        thread.start()
        try:
            result = subprocess.run(["bash", "tests/gateway.sh"], env=ENV | {"BOX_GUARD_BIN": BINARY, "GATEWAY_UPSTREAM": "127.0.0.1:%d" % gateway.server_port, "GATEWAY_OTHER_MODEL": "test-other", "GATEWAY_CLAUDE_MODEL": "test-claude"}, capture_output=True, timeout=4)
            assert result.returncode == 0, (result.returncode, result.stdout, result.stderr)
            assert [(p, v["model"]) for p, v, _ in records] == [("/v1/responses", "test-other"), ("/v1/messages?beta=true", "test-claude")]
            assert all(v["stream"] for _, v, _ in records)
            mode[0] = "incomplete"
            result = subprocess.run(["bash", "tests/gateway.sh"], env=ENV | {"BOX_GUARD_BIN": BINARY, "GATEWAY_UPSTREAM": "127.0.0.1:%d" % gateway.server_port, "GATEWAY_OTHER_MODEL": "test-other", "GATEWAY_CLAUDE_MODEL": "test-claude"}, capture_output=True, timeout=4)
            assert result.returncode == 0, (result.stdout, result.stderr)
            for failure in ["error-responses", "error-messages", "truncated-responses", "truncated-messages"]:
                mode[0] = failure
                result = subprocess.run(["bash", "tests/gateway.sh"], env=ENV | {"BOX_GUARD_BIN": BINARY, "GATEWAY_UPSTREAM": "127.0.0.1:%d" % gateway.server_port, "GATEWAY_OTHER_MODEL": "test-other", "GATEWAY_CLAUDE_MODEL": "test-claude"}, capture_output=True, timeout=4)
                assert result.returncode != 0, failure
        finally:
            gateway.shutdown()
            gateway.server_close()
            thread.join()
        missing = subprocess.run(["bash", "tests/gateway.sh"], env={k: v for k, v in ENV.items() if k not in {"UPSTREAM_TOKEN", "GATEWAY_UPSTREAM", "GATEWAY_OTHER_MODEL", "GATEWAY_CLAUDE_MODEL"}}, capture_output=True, timeout=2)
        assert missing.returncode == 3 and len(missing.stderr.splitlines()) == 1
    print("Broker: startup refusal, private socket, concurrency, idle timeout, recovery, fake gateway, missing login checks passed")


if __name__ == "__main__":
    main()
