#!/usr/bin/env bash
set -euo pipefail
if [[ -z ${UPSTREAM_TOKEN:-} || -z ${GATEWAY_UPSTREAM:-} || -z ${GATEWAY_OTHER_MODEL:-} || -z ${GATEWAY_CLAUDE_MODEL:-} ]]; then
    printf '%s\n' 'Start omp auth-gateway on loopback; set GATEWAY_UPSTREAM, UPSTREAM_TOKEN, GATEWAY_OTHER_MODEL and GATEWAY_CLAUDE_MODEL.' >&2
    exit 3
fi
binary=${BOX_GUARD_BIN:-$(cd "$(dirname "$0")/.." && pwd)/target/debug/box-guard}
exec python3 - "$binary" <<'PY'
import http.client
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time

class Local(http.client.HTTPConnection):
    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.settimeout(100)
        self.sock.connect(self.host)

with tempfile.TemporaryDirectory(prefix="box-guard-gateway-") as folder:
    path = str(Path(folder) / "broker.sock")
    process = subprocess.Popen([sys.argv[1], "broker", path, os.environ["GATEWAY_UPSTREAM"]], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        deadline = time.monotonic() + 2
        while not Path(path).is_socket():
            if process.poll() is not None or time.monotonic() >= deadline:
                sys.exit("Gateway probe: broker did not start; check the loopback address, token and build.")
            time.sleep(0.01)
        for api, model, fields in [
            ("/v1/responses", os.environ["GATEWAY_OTHER_MODEL"], {"input": "Reply OK", "max_output_tokens": 16}),
            ("/v1/messages?beta=true", os.environ["GATEWAY_CLAUDE_MODEL"], {"messages": [{"role": "user", "content": "Reply OK"}], "max_tokens": 16}),
        ]:
            connection = Local(path)
            try:
                connection.request("POST", api, json.dumps({"model": model, "stream": True, **fields}), {"Authorization": "Bearer fake-key", "x-api-key": "fake-key", "Content-Type": "application/json", "anthropic-version": "2023-06-01"})
                response = connection.getresponse()
                if not 200 <= response.status < 300:
                    sys.exit("Gateway probe: a model call failed; check the gateway model list and provider login.")
                length = response.length
                count = 0
                complete = False
                expected = b"response.completed" if api == "/v1/responses" else b"message_stop"
                while line := response.readline(8192):
                    count += len(line)
                    if line.startswith(b"event:"):
                        event = line[6:].strip()
                        if event in (b"error", b"response.failed"):
                            sys.exit("Gateway probe: the model stream reported an error.")
                        complete |= event == expected or (api == "/v1/responses" and event == b"response.incomplete")
                if length is not None and count != length:
                    sys.exit("Gateway probe: the model answer was truncated.")
                if not complete:
                    sys.exit("Gateway probe: the model stream did not complete.")
            except (OSError, http.client.HTTPException):
                sys.exit("Gateway probe: the connection failed; check the running gateway and retry.")
            finally:
                connection.close()
        print("PASS: non-Claude and Claude model calls through box-guard")
    finally:
        process.terminate()
        try:
            process.wait(timeout=2)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()
PY
