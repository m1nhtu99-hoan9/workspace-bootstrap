# box-guard

An untrusted agent can send HTTP requests and terminal codes to the Mac.
The broker replaces the agent's fake key with a gateway token.
Only known screen codes reach the terminal.
JSON bodies pass unchanged.
The model provider can still fetch web addresses.
Do not use v0.1 with secret project content.

## Build and test

```sh
cd tools/box-guard
mise x rust@1.96.0 -- cargo build --locked
mise x rust@1.96.0 -- cargo test --locked
```

On a fresh machine, you also get rustup and Cargo in
`~/.rustup` and `~/.cargo`. Run `~/.cargo/bin/rustup self uninstall` to
remove that installation.

## Model requests

Create a session folder owned by the current user with mode `0700`.
Supply `UPSTREAM_TOKEN` through the environment, not a command argument.
Use a model-limited client token, never the gateway's main token.
Start the broker with a socket inside the session folder and a loopback IP with a port:

```sh
tools/box-guard/target/debug/box-guard broker "$session/b.sock" "$gateway_address"
```

The optional last argument is `authorization` (the default, with `Bearer`) or
`x-api-key`. The socket has mode `0600`. An existing socket is not replaced.
The broker accepts only `POST` to `/v1/messages`, `/v1/responses` and
`/v1/chat/completions`. Only `/v1/messages` also accepts `?beta=true`.
Both inbound key headers are removed. The broker writes a new HTTP head
and one real key header. The broker removes hop-by-hop headers and `Set-Cookie`
in both directions. Upstream headers containing the token are removed;
response bodies are not inspected.

Each connection carries one request. A declared body length or strict chunked
framing is required. Chunk extensions and trailers are refused.
Malformed requests receive `400`; other methods receive `405` and unknown paths
or queries receive `404`. Request bodies over the limit receive `413`.
Oversized heads receive `431`; stalled clients receive `408`.
An unreachable or broken upstream receives `502` before the response starts.
An upstream idle timeout receives `504`. Excess connections receive `503`.
The broker preserves a valid response length or sends the body in chunks.
The final chunk is sent only after a complete upstream body.
If an answer fails or exceeds a limit after its head, the client sees an
incomplete body, not a second HTTP response. For an upstream that uses
connection close as its delimiter, a clean close is the only completion signal.
Server-sent events (SSE) pass before the complete answer arrives.
The broker waits up to 5 seconds for request input. Upstream reads and writes
and client writes have a 270-second idle timeout. The total deadline is 600 seconds. An error response gets a separate
one-second grace period.
A disconnected client can keep a slot while the upstream is silent, until the
idle timeout or total deadline expires. There is no extra disconnect watcher.
The fixed limits and their first-guess reasons are in
[`THREAT_MODEL.md`](../../THREAT_MODEL.md#planned-controls-for-the-agent-box).

## Terminal output

```sh
tools/box-guard/target/debug/box-guard tty -- COMMAND ARGS
```

Run from a terminal; redirected stdin or stdout gives exit `2`.
The child receives keyboard input and window-size changes through a new
pseudo-terminal. The command's exit status is returned.
The child environment does not contain `UPSTREAM_TOKEN`. The child gets
the pseudo-terminal only as stdin, stdout and stderr.
Input and output each have a bounded queue. A full queue pauses its reader;
a slow child or terminal does not end the session.
Allowed output includes text, BEL notifications outside strings,
basic cursor and colour controls, alternate screens,
mouse and focus modes, bracketed paste, synchronized output and Kitty keyboard settings.
Terminal queries, all control strings and 8-bit controls are removed.
Unknown or unfinished sequences are not passed through.

Normal exit, child signals, wrapper `SIGTERM` or `SIGHUP`, and Rust unwinding
restore terminal attributes and descriptor flags.
Normal exit drains the output queue and restores the main screen and cursor.
The display reset clears scroll margins, application keypad, Kitty keyboard
settings on both screens, mouse and paste modes, and text colours.
Signal and panic cleanup do not wait for a stalled terminal.
A `SIGKILL` leaves no opportunity for cleanup. After restoring terminal
attributes, the start script can write the same display reset to the terminal:

```sh
tools/box-guard/target/debug/box-guard reset > /dev/tty
```

In isolated test terminals, omp accepts typing, redraws after resize and exits
normally through the filter. Claude Code accepts typing in its main prompt,
and two Ctrl-C presses end it with status 0.

## Gateway acceptance test

Start an authorized `omp auth-gateway` on loopback yourself.
Set `GATEWAY_UPSTREAM`, `UPSTREAM_TOKEN`, `GATEWAY_OTHER_MODEL` and
`GATEWAY_CLAUDE_MODEL`, then run `tools/box-guard/tests/gateway.sh`.
The acceptance test makes one streaming call per model through a temporary broker.
Each stream must finish with its API's completion event and without an error event.
Declared-length responses must arrive in full.
No login service is started or stopped.
Missing settings give exit `3` with one setup line.
The fake-gateway test checks the script without a login.
A real provider call and login refresh still need an authorized live test.

## Test the Mac's loopback

From the repository root, run `tools/box-guard/tests/localhost.sh`.
You need macOS, Python 3, Colima with Docker, and Apple's `container` with
its system running. Both runtimes need access to Docker Hub on the first run.

The same root probe must reach the Mac's loopback listener from Colima and
leave no connection in the log from the Apple box with `--network none`.
The test creates a fresh Colima profile and deletes its data after the test.
The active Docker context stays unchanged. The test reports PASS only after
cleanup succeeds. Exit `1` means the test could not prove isolation.
Exit `2` means Colima is missing; exit `3` means Apple `container` is missing.
Exit `4` means Docker or Python 3 is missing.
