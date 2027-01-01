#!/usr/bin/env bash
set -euo pipefail

fail() {
    if [[ ${cleanup_active:-} == yes ]]; then error=$1; else printf 'FAIL: %s\n' "$1" >&2; fi
    exit "${2:-1}"
}
command -v colima >/dev/null || fail 'colima is missing' 2
command -v container >/dev/null || fail 'Apple container is missing' 3
for tool in docker python3; do
    command -v "$tool" >/dev/null || fail "$tool is missing" 4
done

image=docker.io/library/python@sha256:2dafa4c95926379dcc636436837cce19e084c7c42cf65f141e011529febca06e
work=$(mktemp -d) || fail 'cannot create a temporary directory'
name=box-guard-localhost-$$
profile=bg-$(python3 -c 'import secrets; print(secrets.token_hex(5))')
listener='' docker_socket='' owned='' apple_started='' child='' watchdog='' result='' error=''
probe_docker() { env -u DOCKER_CONTEXT docker --host "$docker_socket" "$@"; }
wait_group() {
    python3 -c 'import os, sys, time
group = int(sys.argv[1])
for _ in range(50):
    try:
        os.killpg(group, 0)
    except ProcessLookupError:
        sys.exit(0)
    time.sleep(0.1)
sys.exit(1)' "$1"
}
run_timed() {
    local seconds=$1 output=$2 status
    shift 2
    python3 -c 'import os, sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' "$@" >"$output" 2>&1 &
    child=$!
    python3 -c 'import os, signal, sys, time
time.sleep(int(sys.argv[2]))
try:
    open(sys.argv[3], "w").close()
    os.killpg(int(sys.argv[1]), signal.SIGTERM)
    time.sleep(2)
    os.killpg(int(sys.argv[1]), signal.SIGKILL)
except ProcessLookupError:
    pass' "$child" "$seconds" "$output.timeout" &
    watchdog=$!
    if wait "$child"; then status=0; else status=$?; fi
    kill "$watchdog" 2>/dev/null || :
    wait "$watchdog" 2>/dev/null || :
    if [[ -e $output.timeout ]]; then
        kill -KILL -- "-$child" 2>/dev/null || :
        status=1
        if wait_group "$child"; then child=''; fi
    else
        child=''
    fi
    watchdog=''
    return "$status"
}
cleanup() {
    local status=$? failed=0 ids
    trap '' INT TERM HUP
    if [[ -n $watchdog ]]; then kill "$watchdog" 2>/dev/null || :; wait "$watchdog" 2>/dev/null || :; fi
    if [[ -n $child ]]; then
        kill -KILL -- "-$child" 2>/dev/null || :
        kill -KILL "$child" 2>/dev/null || :
        wait "$child" 2>/dev/null || :
        wait_group "$child" || failed=1
    fi
    if [[ -n $apple_started ]]; then
        ids=$(container list -a --quiet) || failed=1
        if grep -Fxq "$name" <<<"$ids"; then container delete --force "$name" || failed=1; fi
    fi
    if [[ -n $docker_socket ]]; then
        ids=$(probe_docker ps -aq --filter "name=^/${name}$") || failed=1
        if [[ -n $ids ]]; then probe_docker rm -f "$name" >/dev/null || failed=1; fi
    fi
    if [[ -n $listener ]]; then kill "$listener" 2>/dev/null || :; wait "$listener" 2>/dev/null || :; fi
    if [[ -n $owned ]]; then
        colima delete "$profile" --force --data >"$work/cleanup" 2>&1 || failed=1
        if [[ -e $HOME/.colima/_lima/_disks/colima-$profile ]]; then
            LIMA_HOME="$HOME/.colima/_lima" limactl disk delete --force "colima-$profile" >>"$work/cleanup" 2>&1 || failed=1
        fi
        if [[ -e $HOME/.colima/$profile || -e $HOME/.colima/_lima/colima-$profile || -e $HOME/.colima/_lima/_disks/colima-$profile ]] ||
            compgen -G "$HOME/.colima/_lima/_disks/colima-$profile-*" >/dev/null; then failed=1; fi
        ids=$(docker context ls --format '{{.Name}}') || failed=1
        if grep -Fxq "colima-$profile" <<<"$ids"; then failed=1; fi
    fi
    rm -rf -- "$work" || failed=1
    if ((failed)); then printf 'FAIL: cleanup failed; check profile %s and test container\n' "$profile" >&2; exit 1; fi
    if [[ -n $error ]]; then printf 'FAIL: %s\n' "$error" >&2; fi
    if ((status == 0)) && [[ -n $result ]]; then printf 'PASS: %s\n' "$result"; fi
    exit "$status"
}
cleanup_active=yes
trap cleanup EXIT
trap 'error=interrupted; exit 130' INT
trap 'error=interrupted; exit 143' TERM
trap 'error=interrupted; exit 129' HUP

profiles=$(colima list --json) || fail 'cannot list Colima profiles'
printf '%s' "$profiles" | python3 -c 'import json, sys
sys.exit(any(p["name"] == sys.argv[1] for p in map(json.loads, sys.stdin)))' "$profile" || fail 'test profile already exists'
contexts=$(docker context ls --format '{{.Name}}') || fail 'cannot list Docker contexts'
if grep -Fxq "colima-$profile" <<<"$contexts" ||
    [[ -e $HOME/.colima/$profile || -e $HOME/.colima/_lima/colima-$profile || -e $HOME/.colima/_lima/_disks/colima-$profile ]] ||
    compgen -G "$HOME/.colima/_lima/_disks/colima-$profile-*" >/dev/null; then
    fail 'test profile already exists'
fi
owned=yes
run_timed 600 "$work/colima" colima start "$profile" --activate=false --save-config=false --mount none --ssh-agent=false --ssh-config=false || fail 'cannot start test Colima profile'
info=$(colima status "$profile" --json) || fail 'cannot read test Colima status'
socket=$(python3 -c 'import json, sys; print(json.load(sys.stdin)["docker_socket"])' <<<"$info") || fail 'test profile needs the Docker runtime'
[[ $socket == unix:///* ]] || fail 'test profile did not report a local Docker socket'
docker_socket=$socket
domains=$(container system dns list --quiet) || fail 'cannot list Apple container DNS names; check container system status'
networks=$(container network list --format json) || fail 'cannot list Apple container gateways'
apple_hosts=$(python3 -c 'import json, socket, sys
for net in json.load(sys.stdin):
    for key in ("ipv4Gateway", "ipv6Gateway"):
        if addr := net["status"].get(key):
            print(addr)
for domain in sys.argv[1].split():
    try:
        for *_, addr in socket.getaddrinfo(domain, None, type=socket.SOCK_STREAM):
            print(addr[0].split("%")[0])
    except socket.gaierror:
        continue' "$domains" <<<"$networks") || fail 'cannot read Apple container addresses'
interfaces=$(/sbin/ifconfig) || fail 'cannot list Mac interface addresses'
hosts=$(awk '$1 == "inet" || $1 == "inet6" {sub(/%.*/, "", $2); print $2}' <<<"$interfaces")

python3 -u - "$work" >"$work/listener" <<'PY' &
from pathlib import Path
import secrets, socket, sys

work = Path(sys.argv[1])
token = secrets.token_hex(16).encode()
with socket.create_server(("127.0.0.1", 0)) as server:
    ready = work / "ready.tmp"
    ready.write_bytes(str(server.getsockname()[1]).encode() + b" " + token + b"\n")
    ready.rename(work / "ready")
    while True:
        conn, _ = server.accept()
        with conn, conn.makefile("rb") as request:
            conn.settimeout(1)
            try:
                key, phase, addr = request.readline(256).strip().split()
            except (OSError, ValueError):
                key = b""
            if key == token:
                print(phase.decode("ascii", "replace"), addr.decode("ascii", "replace"))
                try:
                    conn.sendall(b"ok\n")
                except OSError:
                    continue
            else:
                print("unidentified connection")
PY
listener=$!
for ((i=0; i<50; i++)); do
    [[ -f $work/ready ]] && break
    sleep 0.1
done
if [[ ! -s $work/ready ]] || ! read -r port token <"$work/ready"; then fail 'Mac listener did not start'; fi

probe=$(cat <<'PY'
import ipaddress, os, re, socket, subprocess, sys

port, token, phase, host_list = sys.argv[1:]
if os.geteuid() != 0:
    sys.exit("probe must run as root")
interfaces = [name for _, name in socket.if_nameindex() if name != "lo"]
targets = set()
for host in host_list.split():
    if ":" in host and ipaddress.IPv6Address(host).is_link_local:
        targets.update(f"{host}%{name}" for name in interfaces or ["lo"])
    else:
        targets.add(host)
for family in ("-4", "-6"):
    routes = subprocess.check_output(["ip", family, "route", "show", "table", "all"], text=True)
    for gateway, dev in re.findall(r"\bvia (\S+) dev (\S+)", routes):
        targets.add(f"{gateway}%{dev}" if gateway.lower().startswith("fe80:") else gateway)
addresses = {}
for target in sorted(targets):
    try:
        for family, _, _, _, addr in socket.getaddrinfo(target, port, type=socket.SOCK_STREAM):
            addresses[family, addr] = target
    except socket.gaierror:
        continue
for (family, addr), target in addresses.items():
    with socket.socket(family, socket.SOCK_STREAM) as conn:
        conn.settimeout(0.5)
        try:
            conn.connect(addr)
            conn.sendall(f"{token} {phase} {target}({addr[0]})\n".encode())
            conn.recv(3)
        except OSError:
            continue
print(f"probe tried {len(addresses)} addresses")
PY
)
hosts="localhost 127.0.0.1 ::1 192.168.5.2 host.lima.internal host.docker.internal gateway.docker.internal host.container.internal $domains $apple_hosts $hosts"
run_timed 180 "$work/control" env -u DOCKER_CONTEXT docker --host "$docker_socket" run --rm --name "$name" --network host --user 0 "$image" python3 -c "$probe" "$port" "$token" control "$hosts" || fail 'Colima probe did not complete'
grep -Eq '^probe tried [1-9][0-9]* addresses$' "$work/control" || fail 'Colima probe did not report a completed run'
control=$(awk '$1 == "control" {print $2}' "$work/listener")
[[ -n $control ]] || fail 'Colima probe did not reach the Mac listener'
printf 'Colima reached the Mac listener at:\n%s\n' "$control"
before=$(wc -l <"$work/listener")

apple_started=yes
hosts+=" $(sed -n 's/.*(\([^()]*\))$/\1/p' <<<"$control")"
run_timed 180 "$work/box" container run --rm --name "$name" --network none --user 0 "$image" python3 -c "$probe" "$port" "$token" box "$hosts" || fail 'box runner failed'
python3 -c 'import socket, sys
with socket.create_connection(("127.0.0.1", int(sys.argv[1])), timeout=2) as conn:
    conn.sendall(f"{sys.argv[2]} mac 127.0.0.1\n".encode())
    sys.exit(conn.makefile("rb").readline(3) != b"ok\n")' "$port" "$token" 2>"$work/health" || fail 'Mac listener did not answer after the box probe'
(( $(wc -l <"$work/listener") == before + 1 )) || fail 'a connection reached the Mac listener during the box probe'
grep -Ex 'probe tried [1-9][0-9]* addresses' "$work/box" || fail 'box probe did not report a completed run'
result='no box connection reached the Mac listener'
