# box-guard

Run an agent in a virtual machine without a network with `bin/agent-box`.
Choose omp or Claude Code. On the Mac, the program called `box-guard` checks
the box's output.

## Run an agent in the box

Start your gateway on the Mac's loopback. In a terminal tab, inside a Git repository:

```sh
export AGENT_BOX_UPSTREAM="$gateway_address"   # the gateway loopback IP and port
export UPSTREAM_TOKEN=...   # the token for the box, never the gateway's main token
/path/to/thomas-workspace/bin/agent-box          # omp
/path/to/thomas-workspace/bin/agent-box claude
```

For each missing thing, the script prints one line with the command that fixes it.
The commands include those that build `box-guard` and the image.

The box gets the history of `HEAD`. Uncommitted changes stay on the Mac.
The script refuses shallow repositories. It also refuses SHA-256 repositories.
The box has 4 CPUs and 4 GiB of memory.

The model names in [`image/models.yml`](image/models.yml) must be ones that your
gateway grants to the token. The agent Claude Code requests its own default model.
A change in `image/` changes the image name, so the script asks for a new build.

### When the session ends

When the agent ends with uncommitted changes or commits only on other branches,
choose a shell in the box, destroy the box, or keep it. Destroy still brings back
the commits on the box's branch first. You get the same choice when a signal
ends the screen filter or `container exec` with exit status 128 or higher,
even if Git is clean. Before each status check, the script stops the agent
user's processes in the box, so a job left by the session cannot commit
after a check. If they cannot be stopped, the script says so and keeps
the box.

New commits on the box's branch arrive as `refs/sandboxes/<name>`. For review,
you get a list of every changed file and the review command. The list is cut
at 64 KiB. Your branches, index, working tree and settings stay as they are.

### When the box stays

A box with new commits goes only after the import worked. A box with no new
commits is deleted without an import. A closed terminal or a killed script
leaves the box in place. A `TERM` or `HUP` signal to the script stops the
session and keeps the box. A signal while the box is being made deletes the
box again, but only one that this run created; an older box that took the
name stays and is named.

An export over 100 MiB, a broken export or a failed import also leaves the box
in place. An import can fail, for example, when the returned commits exceed
400 MiB unpacked; other objects of the bundle stay in the temporary copy,
which the import deletes. It can also fail after 60 seconds of CPU time for
one Git step.

The next start names the kept box. Run `agent-box open NAME` to open a shell in
the box. The session ends in the same way. Run `agent-box delete NAME` to
remove the box. While one `agent-box` uses a box, another refuses `open` and
`delete`. It says the box is in use. Both also refuse a lock file or a folder
under `/tmp` that is not a private file owned by you.

If the box cannot be stopped or deleted, the script says so. It prints the box
name and commands to recover. It exits with a status other than 0.

## Known limits

- Nothing limits the disk space of an import before the unpacked size is checked; the bundle itself is at most 100 MiB.
- A failure of `box-guard` or of `container exec` with an exit status below 128 looks like the agent ending.
- A shell in the box whose last command ended by a signal, for example after `Ctrl-C`, passes that status on, so you get the question.
- A `git status` answer made only of null (NUL) bytes reads as a clean box.
- The terminal reset at the end is best effort and bounded: a stalled terminal delays it by at most two seconds.
- When the copy of the project into the box fails, the script prints only its own message; the box's error text is dropped.
- A stash in the box is deleted without a question. Commit the work on a branch first.
  [Decision 0001](../../docs/decisions/0001-run-coding-agents-in-a-box-without-a-network.md#consequences) accepts this loss.
- A `url.*.insteadOf` setting in the repository itself that matches `/tmp` makes the import fail. The box stays. Remove the setting and run `agent-box open`.
- The box has no Git Large File Storage (LFS). Large files stay as pointer files.
- Shift+Enter gives a new line. Shortcuts that need the Kitty keyboard query do not work.

## What box-guard filters

An untrusted agent can send HTTP requests and terminal codes to the Mac.
The broker replaces the agent's fake key with a gateway token, and the terminal
filter passes only known screen codes. JSON bodies pass through unchanged.

**Do not use v0.1 with secret project content.** The model provider can still
fetch web addresses.

## Build and test

```sh
cd tools/box-guard
mise x rust@1.96.0 -- cargo build --locked
mise x rust@1.96.0 -- cargo test --locked
```

On a fresh machine, the installation also puts rustup and Cargo in `~/.rustup`
and `~/.cargo`. To remove that installation, run:

```sh
~/.cargo/bin/rustup self uninstall
```

## Model requests

Create a session folder owned by the current user with mode `0700`. Supply
`UPSTREAM_TOKEN` through the environment, not a command argument. Use a
model-limited client token, never the gateway's main token.

Start the broker with a socket in the session folder and a loopback IP and port:

```sh
tools/box-guard/target/debug/box-guard broker "$session/b.sock" "$gateway_address"
```

The optional last argument selects the authentication header: `authorization`
with `Bearer` is the default; `x-api-key` is the other choice. The socket has
mode `0600`. The broker does not replace an existing socket.

The broker accepts `POST` requests to `/v1/messages`, `/v1/responses` and
`/v1/chat/completions`. Only `/v1/messages` accepts `?beta=true`. Each
connection carries one request. The request must have a declared body length or
strict chunked framing; chunk extensions and trailers are refused.

The broker removes both inbound key headers, writes a new HTTP head and adds one
real key header. It removes hop-by-hop headers and `Set-Cookie` in both
directions. Upstream headers containing the token are removed. Response bodies
are not inspected.

The broker returns these statuses:

- Malformed requests receive `400`, unknown paths or queries receive `404`, and
  other methods receive `405`.
- Stalled clients receive `408`, request bodies over the limit receive `413`,
  and oversized heads receive `431`.
- An unreachable or broken upstream before the response starts gives `502`, an
  upstream idle timeout gives `504`, and excess connections receive `503`.

The broker preserves a valid response length or sends the body in chunks. It
sends the final chunk only after a complete upstream body. If an answer fails or
exceeds a limit after its head, the client sees an incomplete body, not a second
HTTP response. For an upstream that uses connection close as its delimiter, a
clean close is the only completion signal. Server-sent events (SSE) pass before
the complete answer arrives.

The broker waits up to 5 seconds for request input. Upstream reads and writes
and client writes have a 270-second idle timeout. The total deadline is 600
seconds. An error response gets a separate one-second grace period.

A disconnected client can keep a slot while the upstream is silent, until the
idle timeout or total deadline expires. There is no extra disconnect watcher.
The fixed limits and their first-guess reasons are in
[`THREAT_MODEL.md`](../../THREAT_MODEL.md#planned-controls-for-the-agent-box).

## Terminal output

```sh
tools/box-guard/target/debug/box-guard tty -- COMMAND ARGS
```

Run the command from a terminal. Redirected stdin or stdout gives exit `2`. The
child receives keyboard input and window-size changes through a new
pseudo-terminal. The command returns the child's exit status.

The child environment does not contain `UPSTREAM_TOKEN`. The child gets the
pseudo-terminal only as stdin, stdout and stderr. Input and output each have a
bounded queue. A full queue pauses its reader; a slow child or terminal does not
end the session.

Allowed output includes text, bell character (BEL) notifications outside
strings, basic cursor and colour controls, alternate screens, mouse and focus
modes, bracketed paste,
synchronised output and Kitty keyboard settings. Terminal queries, all control
strings and 8-bit controls are removed. Unknown or unfinished sequences do not
pass through.

Normal exit, child signals, wrapper `SIGTERM` or `SIGHUP`, and Rust unwinding
restore terminal attributes and descriptor flags. Normal exit drains the output
queue and restores the main screen and cursor. The display reset clears scroll
margins, application keypad, Kitty keyboard settings on both screens, mouse and
paste modes, and text colours. Signal and panic cleanup do not wait for a
stalled terminal.

A `SIGKILL` leaves no opportunity for cleanup. `bin/agent-box` then restores the
terminal attributes and runs `box-guard reset`, which prints the same display
reset. Another start script can do the same:

```sh
tools/box-guard/target/debug/box-guard reset > /dev/tty
```

In isolated test terminals, omp accepts typing, redraws after resize and exits
normally through the filter. Claude Code accepts typing in its main prompt, and
two quick Ctrl-C presses there end it with status 0.

## Gateway acceptance test

Start an authorised `omp auth-gateway` on loopback yourself. Set
`GATEWAY_UPSTREAM`, `UPSTREAM_TOKEN`, `GATEWAY_OTHER_MODEL` and
`GATEWAY_CLAUDE_MODEL`, then run `tools/box-guard/tests/gateway.sh`.

One streaming call per model goes through a temporary broker. Each
stream must finish with its API's completion event and without an error event.
Declared-length responses must arrive in full. No login service is started or
stopped. Missing settings give exit `3` with one setup line.

The fake-gateway test checks the script without a login. A real provider call
and login refresh still need an authorised live test.

## Test the walls and the life cycle

You need the built `box-guard`, the image and `container system start`.
From the repository root, in a terminal tab that you can watch:

```sh
tools/box-guard/tests/walls.sh
tools/box-guard/tests/lifecycle.py
```

Both use a fake gateway, their own terminals and repositories under `/tmp`.
No login is used and the Mac's clipboard is not touched. `walls.sh` also runs the
loopback test below, so it needs Colima.

## Test the Mac's loopback

From the repository root, run `tools/box-guard/tests/localhost.sh`. You need
macOS, Python 3, Colima with Docker, and Apple's `container` with its system
running. Both runtimes need access to Docker Hub on the first run.

The same root probe must reach the Mac's loopback listener from Colima and leave
no connection in the log from the Apple box with `--network none`. The test
creates a fresh Colima profile and deletes its data after the test. The active
Docker context stays unchanged. The test reports success only after cleanup
succeeds.

Exit `1` means the test could not prove isolation. Exit `2` means Colima is
missing; exit `3` means Apple `container` is missing. Exit `4` means Docker or
Python 3 is missing.
