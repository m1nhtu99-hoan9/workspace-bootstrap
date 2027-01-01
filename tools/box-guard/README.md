# box-guard

The agent box needs filters for model requests and terminal output.
Only the Rust build is ready. Both commands, `broker` and `tty`, exit with code 2.

## Build

```sh
cd tools/box-guard
mise x rust@1.96.0 -- cargo build --locked
```

On a fresh machine, the build command installs rustup and Cargo in
`~/.rustup` and `~/.cargo`. Run `~/.cargo/bin/rustup self uninstall` to
remove that installation.

## Test the Mac's loopback

From the repository root, run `tools/box-guard/tests/localhost.sh`.
You need macOS, Python 3, Colima with Docker, and Apple's `container` with
its system running. Both runtimes need access to Docker Hub on the first run.

The same root probe must reach the Mac's loopback listener from Colima and
leave no connection in the log from the Apple box with `--network none`.
The test creates a fresh Colima profile and deletes its data after the test.
The active Docker context stays unchanged. The test reports PASS only after
cleanup succeeds. Exit 1 means the test could not prove isolation.
Exit 2 means Colima is missing; exit 3 means Apple `container` is missing.
Exit 4 means Docker or Python 3 is missing.
