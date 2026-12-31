use std::process::Command;
#[test]
fn broker_socket_and_gateway_contract() {
    let status = Command::new("python3").args(["tests/runtime.py", env!("CARGO_BIN_EXE_box-guard")]).status().unwrap(); assert!(status.success());
}
#[test]
fn real_pseudo_terminal_lifecycle() {
    let status = Command::new("python3").args(["tests/pty.py", "lifecycle", env!("CARGO_BIN_EXE_box-guard")]).status().unwrap(); assert!(status.success());
}
